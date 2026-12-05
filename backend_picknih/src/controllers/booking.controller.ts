import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";
import { AuthRequest } from "../middleware/authMiddleware";
import {
  calculatePeakReservations,
  parseRentalDateRange,
  StockReservationRow,
  stockReservationsQuery,
} from "../services/stockAvailability.service";

export const getBookings = async (req: AuthRequest, res: Response) => {
  try {
    let query = `
            SELECT bookings.*, users.name AS customer_name,
                   users.email AS customer_email
            FROM bookings
            JOIN users ON bookings.user_id = users.id
        `;

    let params: any[] = [];

    // Customer hanya bisa melihat booking miliknya
    if (req.user?.role === "customer") {
      query += " WHERE bookings.user_id = ?";
      params.push(req.user.id);
    }

    query += " ORDER BY bookings.id DESC";

    const [bookings] = await db.execute(query, params);

    return res.status(200).json({
      success: true,
      data: bookings,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data booking",
    });
  }
};

export const getOperationalSchedule = async (_req: AuthRequest, res: Response) => {
  try {
    const [bookings] = await db.execute<RowDataPacket[]>(
      `SELECT bookings.*, users.name AS customer_name,
              users.email AS customer_email
       FROM bookings
       JOIN users ON bookings.user_id = users.id
       WHERE bookings.status IN ('confirmed', 'rented')
         AND bookings.rental_end >= CURRENT_DATE()
       ORDER BY bookings.rental_start ASC, bookings.id ASC`,
    );

    if (bookings.length === 0) {
      return res.status(200).json({ success: true, data: [] });
    }

    const bookingIds = bookings.map((booking) => Number(booking.id));
    const placeholders = bookingIds.map(() => "?").join(", ");
    const [details] = await db.execute<RowDataPacket[]>(
      `SELECT booking_details.booking_id,
              booking_details.item_id,
              booking_details.package_id,
              booking_details.quantity,
              items.name AS item_name,
              packages.name AS package_name
       FROM booking_details
       LEFT JOIN items ON booking_details.item_id = items.id
       LEFT JOIN packages ON booking_details.package_id = packages.id
       WHERE booking_details.booking_id IN (${placeholders})`,
      bookingIds,
    );

    const detailsByBooking = new Map<number, RowDataPacket[]>();
    for (const detail of details) {
      const bookingId = Number(detail.booking_id);
      const bookingDetails = detailsByBooking.get(bookingId) ?? [];
      bookingDetails.push(detail);
      detailsByBooking.set(bookingId, bookingDetails);
    }

    return res.status(200).json({
      success: true,
      data: bookings.map((booking) => ({
        ...booking,
        details: detailsByBooking.get(Number(booking.id)) ?? [],
      })),
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil jadwal operasional",
    });
  }
};

export const getBookingById = async (req: AuthRequest, res: Response) => {
  try {
    const id = Number(req.params.id);

    let query = `
            SELECT bookings.*, users.name AS customer_name,
                   users.email AS customer_email
            FROM bookings
            JOIN users ON bookings.user_id = users.id
            WHERE bookings.id = ?
        `;

    const params: any[] = [id];

    if (req.user?.role === "customer") {
      query += " AND bookings.user_id = ?";
      params.push(req.user.id);
    }

    const [bookings] = await db.execute<RowDataPacket[]>(query, params);

    if (bookings.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Booking tidak ditemukan",
      });
    }

    const [details] = await db.execute<RowDataPacket[]>(
      `SELECT booking_details.*,
                    items.name AS item_name,
                    packages.name AS package_name
             FROM booking_details
             LEFT JOIN items ON booking_details.item_id = items.id
             LEFT JOIN packages ON booking_details.package_id = packages.id
             WHERE booking_details.booking_id = ?`,
      [id],
    );

    return res.status(200).json({
      success: true,
      data: {
        ...bookings[0],
        details,
      },
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil detail booking",
    });
  }
};

export const createBooking = async (req: AuthRequest, res: Response) => {
  const connection = await db.getConnection();

  try {
    const userId = req.user?.id;
    const {
      rental_start,
      rental_end,
      pickup_method,
      delivery_address,
      delivery_fee = 0,
      details,
    } = req.body;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Silakan login terlebih dahulu",
      });
    }

    if (
      !rental_start ||
      !rental_end ||
      !Array.isArray(details) ||
      details.length === 0
    ) {
      return res.status(400).json({
        success: false,
        message: "Tanggal sewa dan detail barang wajib diisi",
      });
    }

    if (!["self_pickup", "delivery"].includes(pickup_method)) {
      return res.status(400).json({
        success: false,
        message: "Metode pengambilan tidak valid",
      });
    }

    if (pickup_method === "delivery" && !delivery_address) {
      return res.status(400).json({
        success: false,
        message: "Alamat pengantaran wajib diisi",
      });
    }

    let rentalRange;
    try {
      rentalRange = parseRentalDateRange(rental_start, rental_end);
    } catch (error) {
      return res.status(400).json({
        success: false,
        message: error instanceof Error ? error.message : "Tanggal sewa tidak valid",
      });
    }
    if (!rentalRange) {
      return res.status(400).json({
        success: false,
        message: "Tanggal sewa tidak valid",
      });
    }

    const start = new Date(`${rentalRange.start}T00:00:00.000Z`);
    const end = new Date(`${rentalRange.end}T00:00:00.000Z`);

    const duration =
      Math.floor(
        (Date.UTC(end.getFullYear(), end.getMonth(), end.getDate()) -
          Date.UTC(start.getFullYear(), start.getMonth(), start.getDate())) /
          (1000 * 60 * 60 * 24),
      ) + 1;

    await connection.query("SET TRANSACTION ISOLATION LEVEL READ COMMITTED");
    await connection.beginTransaction();

    let totalAmount = Number(delivery_fee);
    const bookingDetails: any[] = [];
    const requestedStock = new Map<number, { quantity: number; name: string }>();

    const addRequestedStock = (
      itemId: number,
      quantity: number,
      name: string,
    ) => {
      const current = requestedStock.get(itemId);
      requestedStock.set(itemId, {
        quantity: (current?.quantity ?? 0) + quantity,
        name,
      });
    };

    for (const detail of details) {
      const quantity = Number(detail.quantity);

      if (!Number.isInteger(quantity) || quantity <= 0) {
        throw new Error("Jumlah pesanan tidak valid");
      }

      // Pesanan barang satuan
      if (detail.item_id && !detail.package_id) {
        const [items] = await connection.execute<RowDataPacket[]>(
          `SELECT id, name, price_per_day, stock
                     FROM items
                     WHERE id = ? AND is_active = TRUE`,
          [detail.item_id],
        );

        if (items.length === 0) {
          throw new Error("Barang tidak ditemukan");
        }

        const item = items[0];
        const unitPrice = Number(item.price_per_day);
        const subtotal = unitPrice * quantity * duration;
        addRequestedStock(Number(item.id), quantity, item.name);

        bookingDetails.push({
          item_id: item.id,
          package_id: null,
          quantity,
          unit_price: unitPrice,
          subtotal,
        });

        totalAmount += subtotal;
      }

      // Pesanan paket
      else if (detail.package_id && !detail.item_id) {
        const [packages] = await connection.execute<RowDataPacket[]>(
          `SELECT id, name, price
                     FROM packages
                     WHERE id = ? AND is_active = TRUE`,
          [detail.package_id],
        );

        if (packages.length === 0) {
          throw new Error("Paket tidak ditemukan");
        }

        const pack = packages[0];
        const unitPrice = Number(pack.price);
        const subtotal = unitPrice * quantity * duration;
        const [packageItems] = await connection.execute<RowDataPacket[]>(
          `SELECT package_details.item_id, package_details.quantity,
                  items.name AS item_name
           FROM package_details
           LEFT JOIN items ON items.id = package_details.item_id
           WHERE package_details.package_id = ?`,
          [pack.id],
        );
        if (packageItems.length === 0) {
          throw new Error(`Paket "${pack.name}" tidak memiliki barang`);
        }
        for (const packageItem of packageItems) {
          addRequestedStock(
            Number(packageItem.item_id),
            quantity * Number(packageItem.quantity),
            packageItem.item_name ?? `Barang #${packageItem.item_id}`,
          );
        }

        bookingDetails.push({
          item_id: null,
          package_id: pack.id,
          quantity,
          unit_price: unitPrice,
          subtotal,
        });

        totalAmount += subtotal;
      } else {
        throw new Error("Detail pesanan tidak valid");
      }
    }

    const requestedItemIds = [...requestedStock.keys()].sort((a, b) => a - b);
    const itemPlaceholders = requestedItemIds.map(() => "?").join(", ");
    const [lockedItems] = await connection.execute<RowDataPacket[]>(
      `SELECT id, name, stock
       FROM items
       WHERE id IN (${itemPlaceholders}) AND is_active = TRUE
       ORDER BY id
       FOR UPDATE`,
      requestedItemIds,
    );
    if (lockedItems.length !== requestedItemIds.length) {
      throw new Error("Salah satu barang dalam pesanan sudah tidak tersedia");
    }

    const [reservationRows] = await connection.execute<StockReservationRow[]>(
      stockReservationsQuery,
      [
        rentalRange.end,
        rentalRange.start,
        rentalRange.end,
        rentalRange.start,
      ],
    );
    const peakReservations = calculatePeakReservations(
      reservationRows,
      rentalRange,
    );
    for (const item of lockedItems) {
      const requested = requestedStock.get(Number(item.id))!;
      const available =
        Number(item.stock) - (peakReservations.get(Number(item.id)) ?? 0);
      if (requested.quantity > available) {
        throw new Error(
          `Stok "${item.name}" tidak cukup untuk tanggal sewa. Tersedia ${Math.max(available, 0)} unit.`,
        );
      }
    }

    // Simpan booking
    const [bookingResult] = await connection.execute<ResultSetHeader>(
      `INSERT INTO bookings
             (user_id, rental_start, rental_end, pickup_method,
              delivery_address, delivery_fee, total_amount)
             VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        userId,
        rental_start,
        rental_end,
        pickup_method,
        pickup_method === "delivery" ? delivery_address : null,
        delivery_fee,
        totalAmount,
      ],
    );

    const bookingId = bookingResult.insertId;

    // Simpan detail booking
    for (const detail of bookingDetails) {
      await connection.execute(
        `INSERT INTO booking_details
                 (booking_id, item_id, package_id, quantity, unit_price, subtotal)
                 VALUES (?, ?, ?, ?, ?, ?)`,
        [
          bookingId,
          detail.item_id,
          detail.package_id,
          detail.quantity,
          detail.unit_price,
          detail.subtotal,
        ],
      );
    }

    await connection.commit();

    return res.status(201).json({
      success: true,
      message: "Booking berhasil dibuat",
      data: {
        booking_id: bookingId,
        rental_start,
        rental_end,
        duration_days: duration,
        total_amount: totalAmount,
        status: "pending_payment",
      },
    });
  } catch (error) {
    await connection.rollback();

    return res.status(400).json({
      success: false,
      message: error instanceof Error ? error.message : "Booking gagal dibuat",
    });
  } finally {
    connection.release();
  }
};

// Admin mengubah status booking
export const updateBookingStatus = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);
    const { status } = req.body;

    const allowedStatus = [
      "pending_payment",
      "waiting_verification",
      "confirmed",
      "rented",
      "completed",
      "cancelled",
    ];

    if (!allowedStatus.includes(status)) {
      return res.status(400).json({
        success: false,
        message: "Status booking tidak valid",
      });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE bookings SET status = ? WHERE id = ?",
      [status, id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Booking tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Status booking berhasil diperbarui",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui status booking",
    });
  }
};
