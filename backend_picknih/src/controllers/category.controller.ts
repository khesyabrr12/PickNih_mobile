import { Request, Response } from "express";
import db from "../config/db";
import { ResultSetHeader, RowDataPacket } from "mysql2";

interface Category extends RowDataPacket {
  id: number;
  name: string;
  description: string | null;
}

export const getCategories = async (req: Request, res: Response) => {
  try {
    const [categories] = await db.query<Category[]>(
      "SELECT * FROM categories ORDER BY id DESC",
    );

    return res.status(200).json({
      success: true,
      data: categories,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil kategori",
    });
  }
};

export const getCategoryById = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    const [categories] = await db.execute<Category[]>(
      "SELECT * FROM categories WHERE id = ?",
      [id],
    );

    if (categories.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      data: categories[0],
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal mengambil kategori",
    });
  }
};

export const createCategory = async (req: Request, res: Response) => {
  try {
    const { name, description } = req.body;

    if (!name || typeof name !== "string" || !name.trim()) {
      return res.status(400).json({
        success: false,
        message: "Nama kategori wajib diisi",
      });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "INSERT INTO categories (name, description) VALUES (?, ?)",
      [name.trim(), description || null],
    );

    return res.status(201).json({
      success: true,
      message: "Kategori berhasil ditambahkan",
      data: {
        id: result.insertId,
        name: name.trim(),
        description: description || null,
      },
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal menambahkan kategori",
    });
  }
};

export const updateCategory = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);
    const { name, description } = req.body;

    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({
        success: false,
        message: "ID kategori tidak valid",
      });
    }

    if (!name || typeof name !== "string" || !name.trim()) {
      return res.status(400).json({
        success: false,
        message: "Nama kategori wajib diisi",
      });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE categories SET name = ?, description = ? WHERE id = ?",
      [name.trim(), description || null, id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Kategori berhasil diperbarui",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui kategori",
    });
  }
};

export const deleteCategory = async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);

    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({
        success: false,
        message: "ID kategori tidak valid",
      });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM categories WHERE id = ?",
      [id],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Kategori berhasil dihapus",
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: "Kategori gagal dihapus. Mungkin masih digunakan barang.",
    });
  }
};
