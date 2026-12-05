import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import db from "./config/db";
import authRoutes from "./routes/auth.routes";
import categoryRoutes from "./routes/category.routes";
import itemRoutes from "./routes/item.routes";
import packageRoutes from "./routes/package.routes";
import userRoutes from "./routes/user.routes";
import bookingRoutes from "./routes/booking.routes";
import paymentRoutes from "./routes/payment.routes";
import returnRoutes from "./routes/return.routes";

dotenv.config();

const app = express();

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use("/api/auth", authRoutes);
app.use("/api/packages", packageRoutes);
app.use("/api/categories", categoryRoutes);
app.use("/api/items", itemRoutes);
app.use("/api/users", userRoutes);
app.use("/api/bookings", bookingRoutes);
app.use("/api/payments", paymentRoutes);
app.use("/api/returns", returnRoutes);

// Route utama
app.get("/", (req, res) => {
  res.json({
    message: "Backend PICK NIH! berhasil dijalankan",
  });
});

// Tes koneksi database
app.get("/test-db", async (req, res) => {
  try {
    const [result] = await db.query("SELECT DATABASE() AS database_name");

    res.status(200).json({
      success: true,
      message: "Database berhasil terhubung!",
      data: result,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Database gagal terhubung",
      error: error instanceof Error ? error.message : "Terjadi kesalahan",
    });
  }
});

const PORT = Number(process.env.PORT) || 3000;

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
