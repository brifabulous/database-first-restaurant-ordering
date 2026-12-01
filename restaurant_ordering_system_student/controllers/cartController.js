import { createCartItem } from "../models/cartModel.js";
import { updateCartItem } from "../models/cartModel.js";
import { deleteCartItem } from "../models/cartModel.js";
import { getAllCartItems } from "../models/cartModel.js";
import { getCartItemById } from "../models/cartModel.js";
import { getCartSummary } from "../models/cartModel.js";



// ========================================
// Add Product to Cart
// ========================================

export async function addCartItemController(req, res) {
    try {

        // Get authenticated member ID from session
        const memberId = req.session.userId;

        // Get product information from request
        const { productId, quantity } = req.body;

        // Check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authentication required"
            });
        }

        // Validate product ID
        if (!productId) {
            return res.status(400).json({
                success: false,
                message: "Product ID is required"
            });
        }

        // Validate quantity
        if (!quantity || quantity <= 0) {
            return res.status(400).json({
                success: false,
                message: "Quantity must be greater than 0"
            });
        }

        // Convert values to numbers
        const parsedProductId = Number(productId);
        const parsedQuantity = Number(quantity);

        if (
            !Number.isInteger(parsedProductId) ||
            !Number.isInteger(parsedQuantity)
        ) {
            return res.status(400).json({
                success: false,
                message: "Product ID and quantity must be valid numbers"
            });
        }

        // Call model
        const cartItem = await createCartItem(
            memberId,
            parsedProductId,
            parsedQuantity
        );

        // Success response
        return res.status(201).json({
            success: true,
            message: "Product added to cart successfully",
            data: cartItem
        });

    } catch (error) {

        console.error("Error adding product to cart:", error);

        // Product does not exist
        if (error.message === "Product not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Product is unavailable
        if (error.message === "Product is unavailable") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        // Cart/product record not found
        if (error.message === "Cart or product not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Unique constraint
        // if (error.message === "Product already exists in cart") {
        //     return res.status(409).json({
        //         success: false,
        //         message: error.message
        //     });
        // }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to add product to cart"
        });
    }
}

// ========================================
// Update Cart Item Quantity
// ========================================

export async function updateCartItemController(req, res) {
    try {

        // Get authenticated member ID from session
        const memberId = req.session.userId;

        // Get cart item ID from URL
        const { cartItemId } = req.params;

        // Get new quantity from request body
        const { quantity } = req.body;

        // Check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authentication required"
            });
        }

        // Validate cart item ID
        if (!cartItemId) {
            return res.status(400).json({
                success: false,
                message: "Cart item ID is required"
            });
        }

        // Validate quantity
        if (quantity === undefined || quantity === null) {
            return res.status(400).json({
                success: false,
                message: "Quantity is required"
            });
        }

        // Convert values to numbers
        const parsedCartItemId = Number(cartItemId);
        const parsedQuantity = Number(quantity);

        // Validate numbers
        if (
            !Number.isInteger(parsedCartItemId) ||
            !Number.isInteger(parsedQuantity)
        ) {
            return res.status(400).json({
                success: false,
                message: "Cart item ID and quantity must be valid numbers"
            });
        }

        // Quantity must be greater than 0
        if (parsedQuantity <= 0) {
            return res.status(400).json({
                success: false,
                message: "Quantity must be greater than 0"
            });
        }

        // Call model
        const updatedCartItem = await updateCartItem(
            memberId,
            parsedCartItemId,
            parsedQuantity
        );

        // Success response
        return res.status(200).json({
            success: true,
            message: "Cart item updated successfully",
            data: updatedCartItem
        });

    } catch (error) {

        console.error("Error updating cart item:", error);

        // Cart item does not exist or does not belong to member
        if (error.message === "Cart item not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Invalid quantity
        if (error.message === "Quantity must be greater than 0") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to update cart item"
        });
    }
}

// ========================================
// Delete Cart Item
// ========================================

export async function deleteCartItemController(req, res) {
    try {

        // Get authenticated member ID from session
        const memberId = req.session.userId;

        // Get cart item ID from URL
        const { cartItemId } = req.params;

        // Check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authentication required"
            });
        }

        // Validate cart item ID
        if (!cartItemId) {
            return res.status(400).json({
                success: false,
                message: "Cart item ID is required"
            });
        }

        // Convert cart item ID to number
        const parsedCartItemId = Number(cartItemId);

        // Validate cart item ID
        if (!Number.isInteger(parsedCartItemId)) {
            return res.status(400).json({
                success: false,
                message: "Cart item ID must be a valid number"
            });
        }

        // Call model
        const deletedCartItem = await deleteCartItem(
            memberId,
            parsedCartItemId
        );

        // Success response
        return res.status(200).json({
            success: true,
            message: "Cart item deleted successfully",
            data: deletedCartItem
        });

    } catch (error) {

        console.error("Error deleting cart item:", error);

        // Cart item does not exist
        // or does not belong to this member
        if (error.message === "Cart item not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to delete cart item"
        });
    }
}

// ========================================
// Get All Cart Items
// ========================================

export async function getAllCartItemsController(req, res) {
    try {

        // Get authenticated member ID from session
        const memberId = req.session.userId;

        // Check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authentication required"
            });
        }

        // Call model
        const cart = await getAllCartItems(memberId);

        // Success response
        return res.status(200).json({
            success: true,
            message: "Cart retrieved successfully",
            data: cart
        });

    } catch (error) {

        console.error("Error retrieving cart:", error);

        // Cart not found
        if (error.message === "Cart not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to retrieve cart"
        });
    }
}

// ========================================
// Get Cart Item By ID
// ========================================

export async function getCartItemByIdController(req, res) {
    try {

        // Get authenticated member ID from session
        const memberId = req.session.userId;

        // Get cart item ID from URL
        const { cartItemId } = req.params;

        // Check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authentication required"
            });
        }

        // Validate cart item ID
        const parsedCartItemId = Number(cartItemId);

        if (!Number.isInteger(parsedCartItemId)) {
            return res.status(400).json({
                success: false,
                message: "Cart item ID must be a valid number"
            });
        }

        // Call model
        const cartItem = await getCartItemById(
            memberId,
            parsedCartItemId
        );

        // Success response
        return res.status(200).json({
            success: true,
            message: "Cart item retrieved successfully",
            data: cartItem
        });

    } catch (error) {

        console.error("Error retrieving cart item:", error);

        // Cart item does not exist or does not belong to member
        if (error.message === "Cart item not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to retrieve cart item"
        });
    }
}

// ========================================
// Get Cart Summary
// ========================================

export async function getCartSummaryController(req, res) {
    try {

        //Get authenticated member ID from session
        const memberId = req.session.userId;

        //check authentication
        if (!memberId) {
            return res.status(401).json({
                success: false,
                message: "Authenication required"
            });
        }

        //call model
        const summary = await getCartSummary(memberId);

        //Success response
        return res.status(200).json({
            success: true,
            message: "Cart summary retrieved successfully",
            data: summary
        });
    } catch (error) {
        console.error("Error retrieveing cart summary:", error);

        //cart not found
        if (error.message === "Cart not found") {
            return res.status(404).json({
                success: false,
                message: error.message
            });
        }


        //unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to retrieve cart summary"
        });
    }
}







