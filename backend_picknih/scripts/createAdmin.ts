import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import mysql from "mysql2/promise";

dotenv.config();

const createAdmin = async () => {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    port: Number(process.env.DB_PORT) || 3306,
  });

  try {
    const [roles]: any = await connection.execute(
      "SELECT id FROM roles WHERE name = 'admin'",
    );

    if (roles.length === 0) {
      throw new Error("Role admin belum tersedia");
    }

    const name = "Admin PICK NIH";
    const email = "admin@picknih.com";
    const password = "AdminPickNih123!";
    const passwordHash = await bcrypt.hash(password, 10);

    const [existing]: any = await connection.execute(
      "SELECT id FROM users WHERE email = ?",
      [email],
    );

    if (existing.length > 0) {
      console.log("Akun admin sudah tersedia");
      return;
    }

    await connection.execute(
      `INSERT INTO users
             (role_id, name, email, password_hash)
             VALUES (?, ?, ?, ?)`,
      [roles[0].id, name, email, passwordHash],
    );

    console.log("Admin berhasil dibuat!");
    console.log("Email:", email);
    console.log("Password:", password);
  } finally {
    await connection.end();
  }
};

createAdmin().catch((error) => {
  console.error("Gagal membuat admin:", error.message);
});
