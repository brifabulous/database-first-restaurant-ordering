import { prisma, Prisma } from "../config/prisma.js";

export async function createCartItem(memberId, productId, quantity) {
    try {
        // Check that the product exists
        const product = await prisma.product.findUnique({
            where: {
                product_id: productId
            }
        });

        if (!product) {
            throw new Error("Product not found");
        }

        // Check that the product is available
        if (product.is_available !== true) {
            throw new Error("Product is unavailable");
        }

        // Find the member's cart
        let cart = await prisma.cart.findUnique({
            where: {
                member_id: memberId
            }
        });

        // Create a cart if the member does not have one
        if (!cart) {
            cart = await prisma.cart.create({
                data: {
                    member_id: memberId
                }
            });
        }

        // Check whether the product is already in the cart
        const existingItem = await prisma.cart_item.findUnique({
            where: {
                cart_id_product_id: {
                    cart_id: cart.cart_id,
                    product_id: productId
                }
            }
        });

        // If the product already exists, increase its quantity
        if (existingItem) {
            return await prisma.cart_item.update({
                where: {
                    cart_item_id: existingItem.cart_item_id
                },
                data: {
                    quantity: {
                        increment: quantity
                    }
                },
                include: {
                    product: true
                }
            });
        }

        // Otherwise, create a new cart item
        return await prisma.cart_item.create({
            data: {
                cart_id: cart.cart_id,
                product_id: productId,
                quantity: quantity,
                unit_price: product.price
            },
            include: {
                product: true
            }
        });

    } catch (error) {

        // Handle Prisma known request errors
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            // Unique constraint violation
            // if (error.code === "P2002") {
            //     throw new Error("Product already exists in cart");
            // }

            // Record not found
            if (error.code === "P2025") {
                throw new Error("Cart or product not found");
            }
        }

        // Pass other errors back to the controller
        throw error;
    }
}

export async function updateCartItem(memberId, cartItemId, quantity) {
    try {
        // Quantity must be greater than 0
        if (quantity <= 0) {
            throw new Error("Quantity must be greater than 0");
        }

        // Find the cart item and verify that it belongs to this member
        const cartItem = await prisma.cart_item.findFirst({
            where: {
                cart_item_id: cartItemId,
                cart: {
                    member_id: memberId
                }
            }
        });

        if (!cartItem) {
            throw new Error("Cart item not found");
        }

        // Update the quantity
        return await prisma.cart_item.update({
            where: {
                cart_item_id: cartItemId
            },
            data: {
                quantity: quantity
            },
            include: {
                product: true
            }
        });

    } catch (error) {

        // Handle Prisma known request errors
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            // Record not found
            if (error.code === "P2025") {
                throw new Error("Cart item not found");
            }
        }

        // Pass other errors back to the controller
        throw error;
    }
}

export async function deleteCartItem(memberId, cartItemId) {
    try {
        // Find the cart item and verify that it belongs to this member
        const cartItem = await prisma.cart_item.findFirst({
            where: {
                cart_item_id: cartItemId,
                cart: {
                    member_id: memberId
                }
            }
        });

        // Cart item does not exist or does not belong to this member
        if (!cartItem) {
            throw new Error("Cart item not found");
        }

        // Delete the cart item
        return await prisma.cart_item.delete({
            where: {
                cart_item_id: cartItemId
            }
        });

    } catch (error) {

        // Handle Prisma known request errors
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            // Record not found
            if (error.code === "P2025") {
                throw new Error("Cart item not found");
            }
        }

        // Pass other errors back to the controller
        throw error;
    }
}

export async function getAllCartItems(memberId) {
    try {
        // Find the member's cart and all cart items
        const cart = await prisma.cart.findUnique({
            where: {
                member_id: memberId
            },
            include: {
                cart_item: {
                    include: {
                        product: true
                    }
                }
            }
        });

        // Member does not have a cart yet
        if (!cart) {
            return {
                cart_id: null,
                items: [],
                totalCost: 0
            };
        }

        // Calculate total cost
        const totalCost = cart.cart_item.reduce((total, item) => {
            return total + Number(item.unit_price) * item.quantity;
        }, 0);

        return {
            cart_id: cart.cart_id,
            items: cart.cart_item,
            totalCost: totalCost.toFixed(2)
        };

    } catch (error) {

        // Handle Prisma known request errors
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            if (error.code === "P2025") {
                throw new Error("Cart not found");
            }
        }

        // Pass other errors back to the controller
        throw error;
    }
}

export async function getCartItemById(memberId, cartItemId) {
    try {
        // Find the cart item and verify that it belongs to this member
        const cartItem = await prisma.cart_item.findFirst({
            where: {
                cart_item_id: cartItemId,
                cart: {
                    member_id: memberId
                }
            },
            include: {
                product: true
            }
        });

        // Cart item does not exist or does not belong to this member
        if (!cartItem) {
            throw new Error("Cart item not found");
        }

        return cartItem;

    } catch (error) {

        // Handle Prisma known request errors
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            // Record not found
            if (error.code === "P2025") {
                throw new Error("Cart item not found");
            }
        }

        // Pass other errors back to the controller
        throw error;
    }
}

export async function getCartSummary(memberId) {
    try {
        // Find the member's cart and all cart items
        const cart = await prisma.cart.findUnique({
            where: {
                member_id: memberId
            },
            include: {
                cart_item: {
                    include: {
                        product: true
                    }
                }
            }
        });

        // Member does not have a cart
        if (!cart) {
            return {
                cart_id: null,
                totalQuantity: 0,
                subtotal: "0.00",
                discount: "0.00",
                total: "0.00"
            };
        }

        // Calculate total quantity and subtotal
        let totalQuantity = 0;
        let subtotal = 0;

        for (const item of cart.cart_item) {
            totalQuantity += item.quantity;

            subtotal +=
                Number(item.unit_price) * item.quantity;
        }

        // ========================================
        // Discount calculation
        // ========================================

        let discount = 0;

        // Add discount rules here later
        // Example:
        //
        // if (subtotal >= 100) {
        //     discount = subtotal * 0.10;
        // }

        // Make sure discount never exceeds subtotal
        discount = Math.min(discount, subtotal);

        // Final checkout price
        const total = subtotal - discount;

        return {
            cart_id: cart.cart_id,
            totalQuantity: totalQuantity,
            subtotal: subtotal.toFixed(2),
            discount: discount.toFixed(2),
            total: total.toFixed(2)
        };

    } catch (error) {

        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            if (error.code === "P2025") {
                throw new Error("Cart not found");
            }
        }

        throw error;
    }
}