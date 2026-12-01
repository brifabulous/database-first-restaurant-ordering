import express from 'express';
import { ensureAuthenticated } from '../middleware/auth.js';
import feedbackController from '../controllers/feedbackController.js';

const router = express.Router();

function requireJson(req, res, next) {
    if (!req.is('application/json')) {
        return res.status(415).json({ success: false, message: 'Expected a JSON request.' });
    }
    next();
}

router.use(ensureAuthenticated);
router.get('/mine', feedbackController.getMemberReviews);
router.get('/product/:productId/eligible-items', feedbackController.getEligibleItems);
router.post('/', requireJson, feedbackController.createReview);
router.patch('/:feedbackId', requireJson, feedbackController.updateReview);
router.delete('/:feedbackId', requireJson, feedbackController.deleteReview);

// GET /feedback/product/:productId
router.get('/product/:productId', feedbackController.getFeedbackByProduct);

// Optional flexible API:
// GET /feedback?memberId=1&productId=3
router.get('/', feedbackController.getFeedback);

export default router;
