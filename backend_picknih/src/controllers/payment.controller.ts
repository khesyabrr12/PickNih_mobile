import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";
import { AuthRequest } from "../middleware/authMiddleware";
import { uploadImage } from "../services/cloudinary.service";

export const getPayments = async (req: AuthRequest, res: Response) => {
  try {
    let query = `
            SELECT payments.*, bookings.user_id,
                   users.name AS customer_name
            FROM payments
            JOIN bookings ON payments.booking_id = bookings.id
            JOIN users ON bookings.user_id = users.id
        `;

    const params: any[] = [];

    if (req.user?.role === "customer") {
      query += " WHERE bookings.user_id = ?";
      params.push(req.user.id);
    }

    query += " ORDER BY payments.id DESC";

    const [payments] = await db.execute(query, params);

    return res.status(200).json({
      success: true,
      data: payments,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data pembayaran",
    });
  }
};

export const createPayment = async (req: AuthRequest, res: Response) => {
  try {
    const { booking_id, payment_method } = req.body;
    const userId = req.user?.id;

    if (!booking_id || !payment_method) {
      return res.status(400).json({
        success: false,
        message: "Booking dan metode pembayaran wajib diisi",
      });
    }

    if (!["bank_transfer", "qris"].includes(payment_method)) {
      return res.status(400).json({
        success: false,
        message: "Metode pembayaran tidak valid",
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Bukti pembayaran wajib diunggah",
      });
    }

    // Pastikan booking milik customer
    const [bookings] = await db.execute<RowDataPacket[]>(
      `SELECT id, user_id, total_amount, status
             FROM bookings
             WHERE id = ? AND user_id = ?`,
      [booking_id, userId],
    );

    if (bookings.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Booking tidak ditemukan",
      });
    }

    const booking = bookings[0];

    if (booking.status !== "pending_payment") {
      return res.status(400).json({
        success: false,
        message: "Booking tidak dalam status menunggu pembayaran",
      });
    }

    // Cek pembayaran sebelumnya
    const [existing] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM payments WHERE booking_id = ?",
      [booking_id],
    );

    if (existing.length > 0) {
      return res.status(409).json({
        success: false,
        message: "Pembayaran untuk booking ini sudah dikirim",
      });
    }

    // Upload bukti ke Cloudinary
    const uploaded = await uploadImage(req.file.buffer, "pick-nih/payments");

    // Simpan pembayaran
    await db.execute(
      `INSERT INTO payments
             (booking_id, payment_method, payment_proof, amount)
             VALUES (?, ?, ?, ?)`,
      [booking_id, payment_method, uploaded.secure_url, booking.total_amount],
    );

    // Ubah status booking
    await db.execute(
      "UPDATE bookings SET status = 'waiting_verification' WHERE id = ?",
      [booking_id],
    );

    return res.status(201).json({
      success: true,
      message: "Bukti pembayaran berhasil dikirim",
      data: {
        booking_id,
        payment_method,
        payment_status: "pending",
      },
    });
  } catch (error) {
    console.error(error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengirim pembayaran",
    });
  }
};

// Admin verifikasi pembayaran
export const verifyPayment = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);
    const { payment_status } = req.body;

    if (!["verified", "rejected"].includes(payment_status)) {
      return res.status(400).json({
        success: false,
        message: "Status verifikasi tidak valid",
      });
    }

    const [payments] = await db.execute<RowDataPacket[]>(
      "SELECT id, booking_id FROM payments WHERE id = ?",
      [id],
    );

    if (payments.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Pembayaran tidak ditemukan",
      });
    }

    await db.execute(
      `UPDATE payments
             SET payment_status = ?,
                 payment_date = CASE WHEN ? = 'verified' THEN CURRENT_TIMESTAMP ELSE NULL END,
                 verified_at = CURRENT_TIMESTAMP
             WHERE id = ?`,
      [payment_status, payment_status, id],
    );

    const bookingStatus =
      payment_status === "verified" ? "confirmed" : "pending_payment";

    await db.execute("UPDATE bookings SET status = ? WHERE id = ?", [
      bookingStatus,
      payments[0].booking_id,
    ]);

    return res.status(200).json({
      success: true,
      message:
        payment_status === "verified"
          ? "Pembayaran berhasil diverifikasi"
          : "Pembayaran ditolak",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memverifikasi pembayaran",
    });
  }
};
