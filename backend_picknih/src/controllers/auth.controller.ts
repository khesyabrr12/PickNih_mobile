import { Request, Response } from "express";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import db from "../config/db";
import { validateRegister, validateLogin } from "../validator/auth.validator";

// REGISTER
export const register = async (req: Request, res: Response) => {
  try {
    const validationError = validateRegister(req.body);

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { name, email, password, phone, address } = req.body;

    // cek apakah email sudah digunakan
    const [existingUser] = await db.execute(
      "SELECT id FROM users WHERE email = ?",
      [email],
    );

    if ((existingUser as any[]).length > 0) {
      return res.status(409).json({
        success: false,
        message: "Email sudah terdaftar",
      });
    }

    // Cari role customer
    const [roles] = await db.execute(
      "SELECT id FROM roles WHERE name = 'customer'",
    );

    const roleData = roles as any[];

    if (roleData.length === 0) {
      return res.status(500).json({
        success: false,
        message: "Role customer belum tersedia di database",
      });
    }

    // Hash password
    const passwordHash = await bcrypt.hash(password, 10);

    // simpan user
    const [result] = await db.execute(
      `INSERT INTO users 
            (role_id, name, email, password_hash, phone, address)
            VALUES (?, ?, ?, ?, ?, ?)`,
      [
        roleData[0].id,
        name.trim(),
        email.trim().toLowerCase(),
        passwordHash,
        phone || null,
        address || null,
      ],
    );

    const insertResult = result as any;

    return res.status(201).json({
      success: true,
      message: "Registrasi berhasil",
      data: {
        id: insertResult.insertId,
        name,
        email,
      },
    });
  } catch (error) {
    console.error("Register error:", error);

    return res.status(500).json({
      success: false,
      message: "Terjadi kesalahan pada server",
    });
  }
};

// LOGIN
export const login = async (req: Request, res: Response) => {
  try {
    const validationError = validateLogin(req.body);

    if (validationError) {
      return res.status(400).json({
        success: false,
        message: validationError,
      });
    }

    const { email, password } = req.body;

    // Cari user berdasarkan email
    const [users] = await db.execute(
      `SELECT users.id, users.name, users.email, users.password_hash,
                    roles.name AS role
             FROM users
             JOIN roles ON users.role_id = roles.id
             WHERE users.email = ?`,
      [email.trim().toLowerCase()],
    );

    const userData = users as any[];

    if (userData.length === 0) {
      return res.status(401).json({
        success: false,
        message: "Email atau password salah",
      });
    }

    const user = userData[0];

    // Cek password
    const passwordMatch = await bcrypt.compare(password, user.password_hash);

    if (!passwordMatch) {
      return res.status(401).json({
        success: false,
        message: "Email atau password salah",
      });
    }

    // Buat token JWT
    const secret = process.env.JWT_SECRET;

    if (!secret) {
      throw new Error("JWT_SECRET belum diatur");
    }

    const token = jwt.sign(
      {
        id: user.id,
        role: user.role,
      },
      secret,
      { expiresIn: "1d" },
    );

    return res.status(200).json({
      success: true,
      message: "Login berhasil",
      data: {
        token,
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
          role: user.role,
        },
      },
    });
  } catch (error) {
    console.error("Login error:", error);

    return res.status(500).json({
      success: false,
      message: "Terjadi kesalahan pada server",
    });
  }
};
