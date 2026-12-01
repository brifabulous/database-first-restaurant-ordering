import express from "express";
import { ensureAuthenticated } from "../middleware/auth.js";
import { checkout } from "../controllers/checkoutController.js";

const router = express.Router();

// POST /checkout
router.post("/", ensureAuthenticated, checkout);

export default router;