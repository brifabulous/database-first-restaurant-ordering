import express from 'express';
import { ensureAuthenticated, ensureAdmin } from '../middleware/auth.js';
import { getDashboard } from '../controllers/dashboardController.js';
import { getMemberOrders } from '../controllers/orderController.js';

const router = express.Router();

router.get('/auth/status', (req, res) => {
    const { userId, userRole, userName } = req.session;
    if (userId) {
        return res.json({
            authenticated: true,
            user: { id: userId, role: userRole, name: userName }
        });
    }
    return res.json({ authenticated: false });
});

router.get('/dashboard', ensureAuthenticated, ensureAdmin, getDashboard);
router.get('/orders/mine', ensureAuthenticated, getMemberOrders);

export default router;
