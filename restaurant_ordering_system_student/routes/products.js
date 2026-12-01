// routes/products.js

import express from "express";
import { prisma, Prisma } from "../config/prisma.js";

const router = express.Router();


// ========================================
// GET /products
// Retrieve all products
// ========================================

router.get("/", async (req, res) => {
    try {

        const products = await prisma.product.findMany({
            orderBy: {
                created_at: "desc"
            }
        });

        return res.json({
            success: true,
            products: products
        });

    } catch (error) {

        console.error("Error fetching products:", error);

        return res.status(500).json({
            success: false,
            message: "Failed to retrieve products"
        });
    }
});


// ========================================
// GET /products/:id
// Retrieve a single product
// ========================================

router.get("/:id", async (req, res) => {
    try {

        const { id } = req.params;

        // Convert URL parameter from string to integer
        const productId = Number(id);

        // Check that ID is a valid number
        if (Number.isNaN(productId)) {
            return res.status(400).json({
                success: false,
                message: "Invalid product ID"
            });
        }

        const product = await prisma.product.findUnique({
            where: {
                product_id: productId
            }
        });

        // Product does not exist
        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        return res.json({
            success: true,
            product: product
        });

    } catch (error) {

        console.error("Error fetching product:", error);

        return res.status(500).json({
            success: false,
            message: "Failed to retrieve product"
        });
    }
});


export default router;