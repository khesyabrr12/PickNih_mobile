import { Router } from "express";
import {
  getUsers,
  getMyProfile,
  updateMyProfile,
  deleteUser,
} from "../controllers/user.controller";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = Router();

router.get("/me", authMiddleware, getMyProfile);
router.put("/me", authMiddleware, updateMyProfile);

// Admin
router.get("/", authMiddleware, roleMiddleware("admin"), getUsers);
router.delete("/:id", authMiddleware, roleMiddleware("admin"), deleteUser);

export default router;
