import express from "express";
import path from "path";
import { fileURLToPath } from "url";
import { ensureAuthenticated } from "../middleware/auth.js";

const router = express.Router();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);


// GET /member/discount
router.get("/discount", ensureAuthenticated, (req, res) => {

    res.sendFile(
        path.join(__dirname, "../views/discount.html")
    );

});

export default router;