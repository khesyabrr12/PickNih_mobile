import { Router } from "express";
import {
  getBookings,
  getOperationalSchedule,
  getBookingById,
  createBooking,
  updateBookingStatus,
} from "../controllers/booking.controller";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = Router();

router.get("/", authMiddleware, getBookings);
router.get(
  "/schedule",
  authMiddleware,
  roleMiddleware("admin"),
  getOperationalSchedule,
);
router.get("/:id", authMiddleware, getBookingById);

router.post("/", authMiddleware, createBooking);

router.patch(
  "/:id/status",
  authMiddleware,
  roleMiddleware("admin"),
  updateBookingStatus,
);

export default router;
