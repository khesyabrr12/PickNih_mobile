import { Request, Response } from "express";
import { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/db";
import { AuthRequest } from "../middleware/authMiddleware";

export const getUsers = async (req: Request, res: Response) => {
  try {
    const [users] = await db.query(
      `SELECT users.id, users.name, users.email,
                    users.phone, users.address, users.created_at,
                    roles.name AS role
             FROM users
             JOIN roles ON users.role_id = roles.id
             ORDER BY users.id DESC`,
    );

    return res.status(200).json({
      success: true,
      data: users,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data user",
    });
  }
};

export const getMyProfile = async (req: AuthRequest, res: Response) => {
  try {
    const userId = req.user?.id;

    const [users] = await db.query<RowDataPacket[]>(
      `SELECT id, name, email, phone, address, created_at
             FROM users WHERE id = ?`,
      [userId],
    );

    if (users.length === 0) {
      return res.status(404).json({
        success: false,
        message: "User tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      data: users[0],
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil profil",
    });
  }
};

export const updateMyProfile = async (req: AuthRequest, res: Response) => {
  try {
    const userId = req.user?.id;
    const { name, phone, address } = req.body;

    if (!name || typeof name !== "string" || name.trim().length < 2) {
      return res.status(400).json({
        success: false,
        message: "Nama minimal 2 karakter",
      });
    }

    await db.execute(
      `UPDATE users SET name = ?, phone = ?, address = ?
             WHERE id = ?`,
      [name.trim(), phone || null, address || null, userId],
    );

    return res.status(200).json({
      success: true,
      message: "Profil berhasil diperbarui",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui profil",
    });
  }
};

export const deleteUser = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM users WHERE id = ? AND role_id = (SELECT id FROM roles WHERE name = 'customer')",
      [id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Customer tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Customer berhasil dihapus",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Customer tidak dapat dihapus karena memiliki transaksi",
    });
  }
};
