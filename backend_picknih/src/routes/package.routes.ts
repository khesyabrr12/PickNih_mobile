import { Router } from "express";
import {
  getPackages,
  getPackageById,
  createPackage,
  updatePackage,
  deletePackage,
} from "../controllers/package.controller";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";
import upload from "../middleware/uploadMiddleware";

const router = Router();

router.get("/", getPackages);
router.get("/:id", getPackageById);

router.post(
  "/",
  authMiddleware,
  roleMiddleware("admin"),
  upload.single("image"),
  createPackage,
);

router.put(
  "/:id",
  authMiddleware,
  roleMiddleware("admin"),
  upload.single("image"),
  updatePackage,
);

router.delete("/:id", authMiddleware, roleMiddleware("admin"), deletePackage);

export default router;
