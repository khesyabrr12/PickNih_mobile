import { Router } from "express";
import {
  getItems,
  getItemById,
  createItem,
  updateItem,
  deleteItem,
} from "../controllers/item.controller";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";
import upload from "../middleware/uploadMiddleware";

const router = Router();

// Public
router.get("/", getItems);
router.get("/:id", getItemById);

// Admin only
router.post(
  "/",
  authMiddleware,
  roleMiddleware("admin"),
  upload.single("image"),
  createItem,
);

router.put(
  "/:id",
  authMiddleware,
  roleMiddleware("admin"),
  upload.single("image"),
  updateItem,
);

router.delete("/:id", authMiddleware, roleMiddleware("admin"), deleteItem);

export default router;
