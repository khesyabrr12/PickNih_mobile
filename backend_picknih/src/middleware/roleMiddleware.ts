import { Response, NextFunction } from "express";
import { AuthRequest } from "./authMiddleware";

const roleMiddleware = (...roles: string[]) => {
  return (req: AuthRequest, res: Response, next: NextFunction) => {
    if (!req.user) {
      res.status(401).json({
        success: false,
        message: "Silakan login terlebih dahulu",
      });
      return;
    }

    if (!roles.includes(req.user.role)) {
      res.status(403).json({
        success: false,
        message: "Anda tidak memiliki akses",
      });
      return;
    }

    next();
  };
};

export default roleMiddleware;
