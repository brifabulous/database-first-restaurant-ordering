// routes/productsPage.js

import express from "express";
import path from "path";
import { fileURLToPath } from "url";
import { ensureAuthenticated } from "../middleware/auth.js";

const router = express.Router();

// ES module equivalent of __dirname
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);


// ========================================
// GET /member/products
// Serve products page
// ========================================

router.get("/products", ensureAuthenticated, (req, res) => {
    res.sendFile(
        path.join(__dirname, "../views/products.html")
    );
});


// ========================================
// GET /member/product-detail
// Serve product detail page
// ========================================

router.get("/product-detail", ensureAuthenticated, (req, res) => {
    res.sendFile(
        path.join(__dirname, "../views/product-detail.html")
    );
});

router.get("/reviews", ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, "../views/feedback/index.html"));
});

router.get("/orders", ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, "../views/orders.html"));
});

router.get('/cart', ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, '../views/cart.html'));
});

router.get('/checkout', ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, '../views/checkout.html'));
});


export default router;
