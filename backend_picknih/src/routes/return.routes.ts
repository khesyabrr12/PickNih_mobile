import { Router } from "express";
import {
  getReturns,
  getReturnByBooking,
  markReturned,
  checkReturn,
} from "../controllers/return.controller";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = Router();

router.get("/", authMiddleware, roleMiddleware("admin"), getReturns);

router.get("/:bookingId", authMiddleware, getReturnByBooking);

router.post(
  "/:bookingId/mark-returned",
  authMiddleware,
  roleMiddleware("admin"),
  markReturned,
);

router.patch(
  "/:bookingId/check",
  authMiddleware,
  roleMiddleware("admin"),
  checkReturn,
);

export default router;
