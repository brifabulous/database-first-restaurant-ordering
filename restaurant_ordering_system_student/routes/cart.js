import express from "express";
import { ensureAuthenticated } from "../middleware/auth.js";
import {
    addCartItemController,
    updateCartItemController,
    deleteCartItemController,
    getAllCartItemsController,
    getCartItemByIdController,
    getCartSummaryController
} from "../controllers/cartController.js";

const router = express.Router();


// POST /cart/items
router.post("/items", ensureAuthenticated, addCartItemController);

// PUT /cart/items/:cartItemId
router.put(
    "/items/:cartItemId",
    ensureAuthenticated,
    updateCartItemController
);

// DELETE /cart/items/:cartItemId
router.delete(
    "/items/:cartItemId",
    ensureAuthenticated,
    deleteCartItemController
);

// GET /cart/items
router.get(
    "/items",
    ensureAuthenticated,
    getAllCartItemsController
);

// GET /cart/items/:cartItemId
router.get(
    "/items/:cartItemId",
    ensureAuthenticated,
    getCartItemByIdController
);

// GET /cart/summary
router.get(
    "/summary",
    ensureAuthenticated,
    getCartSummaryController
);


export default router;