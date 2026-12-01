import {
    getActiveDiscounts,
    getDiscountSummary
} from "../models/discountModel.js";

// ========================================
// Get Active Discounts
// ========================================

export async function getActiveDiscountsController(req, res) {

    try {

        const discounts = await getActiveDiscounts();

        return res.status(200).json({
            success: true,
            discounts: discounts
        });

    } catch (error) {

        console.error(
            "Error getting active discounts:",
            error
        );

        return res.status(500).json({
            success: false,
            message: "Failed to retrieve active discounts"
        });
    }
}

// ========================================
// Get Discount Summary
// ========================================

export async function getDiscountSummaryController(req, res) {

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

        // Get calculated discount summary
        const summary =
            await getDiscountSummary(memberId);

        return res.status(200).json({
            success: true,
            message: "Discount summary calculated successfully",
            data: summary
        });

    } catch (error) {

        console.error(
            "Error getting discount summary:",
            error
        );

        // Cart does not exist
        if (error.message === "Cart not found") {

            return res.status(404).json({
                success: false,
                message: "Cart not found"
            });
        }

        // Unknown server error
        return res.status(500).json({
            success: false,
            message: "Failed to calculate discount summary"
        });
    }
}