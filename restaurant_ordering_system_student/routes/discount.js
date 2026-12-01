import express from "express";
import { ensureAuthenticated } from "../middleware/auth.js";
import { getDiscountSummary } from "../models/discountModel.js";

import {
    getActiveDiscountsController,
    getDiscountSummaryController
} from "../controllers/discountController.js";

const router = express.Router();

// GET /discount/summary
// router.get("/summary", ensureAuthenticated, async (req, res) => {

//     try {

//         const memberId = req.session.userId;

//         const summary =
//             await getDiscountSummary(memberId);

//         return res.status(200).json({
//             success: true,
//             data: summary
//         });

//     } catch (error) {

//         console.error(
//             "Error getting discount summary:",
//             error
//         );

//         if (error.message === "Cart not found") {

//             return res.status(404).json({
//                 success: false,
//                 message: "Cart not found"
//             });
//         }

//         return res.status(500).json({
//             success: false,
//             message: "Failed to calculate discount summary"
//         });
//     }
// });

// GET /discounts
router.get(
    "/",
    ensureAuthenticated,
    getActiveDiscountsController
);

// GET /discounts/summary
router.get(
    "/summary",
    ensureAuthenticated,
    getDiscountSummaryController
);


export default router;