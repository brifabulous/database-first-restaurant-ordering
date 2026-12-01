import { placeOrder } from "../models/checkoutModel.js";

// ========================================
// Place Order / Checkout
// ========================================

export async function checkout(req, res) {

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

        const { expectedTotal } = req.body ?? {};
        if (expectedTotal !== undefined &&
            (typeof expectedTotal !== "number" || !Number.isFinite(expectedTotal) || expectedTotal < 0)) {
            return res.status(400).json({ success: false, message: "Invalid checkout total." });
        }

        const result = await placeOrder(memberId, expectedTotal);
        if (result.conflict) {
            return res.status(409).json({ success: false, message: result.conflict });
        }

        // Successful checkout
        return res.status(200).json({
            success: true,
            message: "Order placed successfully",
            order_id: result.order_id,
            total_amount: result.total_amount
        });

    } catch (error) {

        console.error(
            "Checkout error:",
            error
        );

        return res.status(500).json({
            success: false,
            message: "Failed to process checkout"
        });
    }
}
