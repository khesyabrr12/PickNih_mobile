import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";
import { validatePackage } from "../validator/package.validator";
import { uploadImage } from "../services/cloudinary.service";
import {
  calculatePeakReservations,
  parseRentalDateRange,
  RentalDateRange,
  StockReservationRow,
  stockReservationsQuery,
} from "../services/stockAvailability.service";

const getRentalRange = async (
  startValue: unknown,
  endValue: unknown,
): Promise<RentalDateRange> => {
  const requestedRange = parseRentalDateRange(startValue, endValue);
  if (requestedRange) return requestedRange;

  const [rows] = await db.query<RowDataPacket[]>(
    "SELECT DATE_FORMAT(CURRENT_DATE(), '%Y-%m-%d') AS today",
  );
  return { start: rows[0].today, end: rows[0].today };
};

const getPackagesWithAvailability = async (
  range: RentalDateRange,
  id?: number,
) => {
  const packageQuery = `
    SELECT * FROM packages
    WHERE is_active = TRUE
      ${id === undefined ? "" : "AND id = ?"}
    ${id === undefined ? "ORDER BY id DESC" : ""}
  `;
  const [packages] =
    id === undefined
      ? await db.query<RowDataPacket[]>(packageQuery)
      : await db.execute<RowDataPacket[]>(packageQuery, [id]);

  const [requirements] = await db.execute<RowDataPacket[]>(
    `SELECT package_details.package_id, package_details.item_id,
            package_details.quantity, COALESCE(items.stock, 0) AS stock
     FROM package_details
     LEFT JOIN items
       ON items.id = package_details.item_id AND items.is_active = TRUE`,
  );
  const [reservations] = await db.execute<StockReservationRow[]>(
    stockReservationsQuery,
    [range.end, range.start, range.end, range.start],
  );
  const peakReservations = calculatePeakReservations(reservations, range);
  const requirementsByPackage = new Map<number, Map<number, number>>();
  const stockByItem = new Map<number, number>();

  for (const requirement of requirements) {
    const packageId = Number(requirement.package_id);
    const itemId = Number(requirement.item_id);
    const items = requirementsByPackage.get(packageId) ?? new Map<number, number>();
    items.set(itemId, (items.get(itemId) ?? 0) + Number(requirement.quantity));
    requirementsByPackage.set(packageId, items);
    stockByItem.set(itemId, Number(requirement.stock));
  }

  return packages.map((pack) => {
    const items = requirementsByPackage.get(Number(pack.id));
    const availableQuantity =
      !items || items.size === 0
        ? 0
        : Math.min(
            ...[...items.entries()].map(([itemId, required]) =>
              Math.floor(
                Math.max(
                  (stockByItem.get(itemId) ?? 0) -
                    (peakReservations.get(itemId) ?? 0),
                  0,
                ) / required,
              ),
            ),
          );
    return { ...pack, available_quantity: availableQuantity };
  });
};

export const getPackages = async (req: Request, res: Response) => {
  try {
    const range = await getRentalRange(
      req.query.rental_start,
      req.query.rental_end,
    );
    const packages = await getPackagesWithAvailability(range);

    return res.status(200).json({
      success: true,
      data: packages,
    });
  } catch (error) {
    if (error instanceof Error && error.message.startsWith("Tanggal")) {
      return res.status(400).json({ success: false, message: error.message });
    }
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data paket",
    });
  }
};

export const getPackageById = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    const range = await getRentalRange(
      req.query.rental_start,
      req.query.rental_end,
    );
    const packages = await getPackagesWithAvailability(range, id);

    if (packages.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Paket tidak ditemukan",
      });
    }

    const [details] = await db.execute<RowDataPacket[]>(
      `SELECT package_details.item_id,
                    package_details.quantity,
                    items.name AS item_name,
                    items.image AS item_image
             FROM package_details
             JOIN items ON package_details.item_id = items.id
             WHERE package_details.package_id = ?`,
      [id],
    );

    return res.status(200).json({
      success: true,
      data: {
        ...packages[0],
        items: details,
      },
    });
  } catch (error) {
    if (error instanceof Error && error.message.startsWith("Tanggal")) {
      return res.status(400).json({ success: false, message: error.message });
    }
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil detail paket",
    });
  }
};

export const createPackage = async (req: Request, res: Response) => {
  const connection = await db.getConnection();

  try {
    // Parse items dari form-data
    let items = req.body.items;

    if (typeof items === "string") {
      try {
        items = JSON.parse(items);
      } catch {
        return res.status(400).json({
          success: false,
          message: "Format items tidak valid",
        });
      }
    }

    // Validasi package setelah items di-parse
    const validationError = validatePackage({
      ...req.body,
      items,
    });

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { name, description, price } = req.body;

    let imageUrl: string | null = null;

    // Upload gambar ke Cloudinary
    if (req.file) {
      const uploaded = await uploadImage(req.file.buffer, "pick-nih/packages");

      imageUrl = uploaded.secure_url;
    }

    // Pastikan semua item tersedia
    for (const item of items) {
      const [rows] = await connection.execute<RowDataPacket[]>(
        "SELECT id FROM items WHERE id = ? AND is_active = TRUE",
        [item.item_id],
      );

      if (rows.length === 0) {
        return res.status(404).json({
          success: false,
          message: `Barang ID ${item.item_id} tidak ditemukan`,
        });
      }
    }

    await connection.beginTransaction();

    // Insert data package
    const [result] = await connection.execute<ResultSetHeader>(
      `INSERT INTO packages (name, description, price, image)
       VALUES (?, ?, ?, ?)`,
      [name.trim(), description || null, price, imageUrl],
    );

    const packageId = result.insertId;

    // Insert isi package
    for (const item of items) {
      await connection.execute(
        `INSERT INTO package_details (package_id, item_id, quantity)
         VALUES (?, ?, ?)`,
        [packageId, item.item_id, item.quantity],
      );
    }

    await connection.commit();

    return res.status(201).json({
      success: true,
      message: "Paket berhasil ditambahkan",
      data: {
        id: packageId,
        name,
        price,
        image: imageUrl,
        items,
      },
    });
  } catch (error) {
    await connection.rollback();

    console.error(error);

    return res.status(500).json({
      success: false,
      message: "Gagal menambahkan paket",
    });
  } finally {
    connection.release();
  }
};

export const updatePackage = async (req: Request, res: Response) => {
  const connection = await db.getConnection();

  try {
    const id = Number(req.params.id);

    const validationError = validatePackage(req.body);

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { name, description, price, items } = req.body;

    const [existing] = await connection.execute<RowDataPacket[]>(
      "SELECT id, image FROM packages WHERE id = ? AND is_active = TRUE",
      [id],
    );

    if (existing.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Paket tidak ditemukan",
      });
    }

    let imageUrl = existing[0].image;

    if (req.file) {
      const uploaded = await uploadImage(req.file.buffer, "pick-nih/packages");

      imageUrl = uploaded.secure_url;
    }

    for (const item of items) {
      const [rows] = await connection.execute<RowDataPacket[]>(
        "SELECT id FROM items WHERE id = ? AND is_active = TRUE",
        [item.item_id],
      );

      if (rows.length === 0) {
        return res.status(404).json({
          success: false,
          message: `Barang ID ${item.item_id} tidak ditemukan`,
        });
      }
    }

    await connection.beginTransaction();

    await connection.execute(
      `UPDATE packages
             SET name = ?, description = ?, price = ?, image = ?
             WHERE id = ?`,
      [name.trim(), description || null, price, imageUrl, id],
    );

    await connection.execute(
      "DELETE FROM package_details WHERE package_id = ?",
      [id],
    );

    for (const item of items) {
      await connection.execute(
        `INSERT INTO package_details (package_id, item_id, quantity)
                 VALUES (?, ?, ?)`,
        [id, item.item_id, item.quantity],
      );
    }

    await connection.commit();

    return res.status(200).json({
      success: true,
      message: "Paket berhasil diperbarui",
    });
  } catch (error) {
    await connection.rollback();

    console.error(error);

    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui paket",
    });
  } finally {
    connection.release();
  }
};

export const deletePackage = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE packages SET is_active = FALSE WHERE id = ? AND is_active = TRUE",
      [id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Paket tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Paket berhasil dinonaktifkan",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal menghapus paket",
    });
  }
};
