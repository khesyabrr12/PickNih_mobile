import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";
import { validateItem } from "../validator/item.validator";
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

const getItemsWithAvailability = async (
  range: RentalDateRange,
  id?: number,
) => {
  const itemQuery = `
    SELECT items.*, categories.name AS category_name
    FROM items
    LEFT JOIN categories ON items.category_id = categories.id
    WHERE items.is_active = TRUE
      ${id === undefined ? "" : "AND items.id = ?"}
    ${id === undefined ? "ORDER BY items.id DESC" : ""}
  `;
  const [items] =
    id === undefined
      ? await db.query<RowDataPacket[]>(itemQuery)
      : await db.execute<RowDataPacket[]>(itemQuery, [id]);

  const [reservations] = await db.execute<StockReservationRow[]>(
    stockReservationsQuery,
    [range.end, range.start, range.end, range.start],
  );
  const peakReservations = calculatePeakReservations(reservations, range);

  return items.map((item) => {
    const reserved = peakReservations.get(Number(item.id)) ?? 0;
    const available = Math.max(Number(item.stock) - reserved, 0);
    return {
      ...item,
      reserved_today: reserved,
      available_today: available,
      reserved_for_range: reserved,
      available_for_range: available,
    };
  });
};

export const getItems = async (req: Request, res: Response) => {
  try {
    const range = await getRentalRange(
      req.query.rental_start,
      req.query.rental_end,
    );
    const items = await getItemsWithAvailability(range);

    return res.status(200).json({
      success: true,
      data: items,
    });
  } catch (error) {
    if (error instanceof Error && error.message.startsWith("Tanggal")) {
      return res.status(400).json({ success: false, message: error.message });
    }
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data barang",
    });
  }
};

export const getItemById = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({
        success: false,
        message: "ID barang tidak valid",
      });
    }

    const range = await getRentalRange(
      req.query.rental_start,
      req.query.rental_end,
    );
    const items = await getItemsWithAvailability(range, id);

    if (items.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Barang tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      data: items[0],
    });
  } catch (error) {
    if (error instanceof Error && error.message.startsWith("Tanggal")) {
      return res.status(400).json({ success: false, message: error.message });
    }
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil detail barang",
    });
  }
};

export const createItem = async (req: Request, res: Response) => {
  try {
    const validationError = validateItem(req.body);

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { category_id, name, description, price_per_day, stock } = req.body;

    // Cek kategori
    const [categories] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM categories WHERE id = ?",
      [category_id],
    );

    if (categories.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    let imageUrl: string | null = null;

    if (req.file) {
      const uploaded = await uploadImage(req.file.buffer, "pick-nih/items");

      imageUrl = uploaded.secure_url;
    }

    const [result] = await db.execute<ResultSetHeader>(
      `INSERT INTO items
             (category_id, name, description, price_per_day, stock, image)
             VALUES (?, ?, ?, ?, ?, ?)`,
      [
        category_id,
        name.trim(),
        description || null,
        price_per_day,
        stock,
        imageUrl,
      ],
    );

    return res.status(201).json({
      success: true,
      message: "Barang berhasil ditambahkan",
      data: {
        id: result.insertId,
        name,
        image: imageUrl,
      },
    });
  } catch (error) {
    console.error(error);

    return res.status(500).json({
      success: false,
      message: "Gagal menambahkan barang",
    });
  }
};

export const updateItem = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({
        success: false,
        message: "ID barang tidak valid",
      });
    }

    const validationError = validateItem(req.body);

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { category_id, name, description, price_per_day, stock } = req.body;

    const [existingItems] = await db.execute<RowDataPacket[]>(
      "SELECT id, image FROM items WHERE id = ?",
      [id],
    );

    if (existingItems.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Barang tidak ditemukan",
      });
    }

    const [categories] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM categories WHERE id = ?",
      [category_id],
    );

    if (categories.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    let imageUrl = existingItems[0].image;

    // Jika admin mengunggah gambar baru
    if (req.file) {
      const uploaded = await uploadImage(req.file.buffer, "pick-nih/items");

      imageUrl = uploaded.secure_url;
    }

    await db.execute(
      `UPDATE items
             SET category_id = ?, name = ?, description = ?,
                 price_per_day = ?, stock = ?, image = ?
             WHERE id = ?`,
      [
        category_id,
        name.trim(),
        description || null,
        price_per_day,
        stock,
        imageUrl,
        id,
      ],
    );

    return res.status(200).json({
      success: true,
      message: "Barang berhasil diperbarui",
    });
  } catch (error) {
    console.error(error);

    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui barang",
    });
  }
};

export const deleteItem = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({
        success: false,
        message: "ID barang tidak valid",
      });
    }

    // Soft delete agar data historis sewa tetap aman
    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE items SET is_active = FALSE WHERE id = ? AND is_active = TRUE",
      [id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Barang tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Barang berhasil dinonaktifkan",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal menghapus barang",
    });
  }
};
