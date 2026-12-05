import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";

export const getReturns = async (req: Request, res: Response) => {
  try {
    const [returns] = await db.query(
      `SELECT returns.*, bookings.user_id,
                    users.name AS customer_name
             FROM returns
             JOIN bookings ON returns.booking_id = bookings.id
             JOIN users ON bookings.user_id = users.id
             ORDER BY returns.booking_id DESC`,
    );

    return res.status(200).json({
      success: true,
      data: returns,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data pengembalian",
    });
  }
};

export const getReturnByBooking = async (req: Request, res: Response) => {
  try {
    const bookingId = Number(req.params.bookingId);

    const [returns] = await db.execute<RowDataPacket[]>(
      "SELECT * FROM returns WHERE booking_id = ?",
      [bookingId],
    );

    if (returns.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Data pengembalian belum tersedia",
      });
    }

    return res.status(200).json({
      success: true,
      data: returns[0],
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data pengembalian",
    });
  }
};

// Admin menandai barang sudah dikembalikan
export const markReturned = async (req: Request, res: Response) => {
  try {
    const bookingId = Number(req.params.bookingId);

    const [bookings] = await db.execute<RowDataPacket[]>(
      "SELECT id, status FROM bookings WHERE id = ?",
      [bookingId],
    );

    if (bookings.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Booking tidak ditemukan",
      });
    }

    const [existing] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM returns WHERE booking_id = ?",
      [bookingId],
    );

    if (existing.length > 0) {
      return res.status(409).json({
        success: false,
        message: "Data pengembalian sudah dibuat",
      });
    }

    await db.execute(
      `INSERT INTO returns (booking_id, return_status, return_date)
             VALUES (?, 'returned', CURRENT_TIMESTAMP)`,
      [bookingId],
    );

    await db.execute("UPDATE bookings SET status = 'completed' WHERE id = ?", [
      bookingId,
    ]);

    return res.status(201).json({
      success: true,
      message: "Barang berhasil ditandai sudah dikembalikan",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memproses pengembalian",
    });
  }
};

// Admin mengecek kondisi barang
export const checkReturn = async (req: Request, res: Response) => {
  try {
    const bookingId = Number(req.params.bookingId);
    const { item_condition, notes } = req.body;

    const allowedConditions = ["good", "damaged", "incomplete"];

    if (!allowedConditions.includes(item_condition)) {
      return res.status(400).json({
        success: false,
        message: "Kondisi barang tidak valid",
      });
    }

    const [existing] = await db.execute<ResultSetHeader>(
      `UPDATE returns
             SET item_condition = ?, notes = ?, return_status = 'checked'
             WHERE booking_id = ? AND return_status = 'returned'`,
      [item_condition, notes || null, bookingId],
    );

    if (existing.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Pengembalian belum tercatat atau sudah diperiksa",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Kondisi barang berhasil diperiksa",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memeriksa kondisi barang",
    });
  }
};
