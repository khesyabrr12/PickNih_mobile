
import { Router } from "express";
import {
    getPayments,
    createPayment,
    verifyPayment
} from "../controllers/payment.controller"

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";
import upload from "../middleware/uploadMiddleware";

const router = Router();

router.get("/", authMiddleware, getPayments);

router.post(
    "/",
    authMiddleware,
    upload.single("payment_proof"),
    createPayment
);

router.patch(
    "/:id/verify",
    authMiddleware,
    roleMiddleware("admin"),
    verifyPayment
);

export default router;
