import express from 'express';
import { fileURLToPath } from 'node:url';
import { ensureAuthenticated, ensureAdmin } from '../middleware/auth.js';

const router = express.Router();

// Dashboard page
router.get('/', ensureAuthenticated, ensureAdmin, (req, res) => {
    res.sendFile(fileURLToPath(new URL('../views/dashboard.html', import.meta.url)));
});

export default router;
