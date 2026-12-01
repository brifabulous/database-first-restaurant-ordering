// controllers/feedbackController.js
import Feedback from '../models/Feedback.js';

function parseId(value) {
  if (typeof value !== 'string' && typeof value !== 'number') return null;
  if (!/^\d+$/.test(String(value))) return null;
  const id = Number(value);
  return id > 0 && id <= 2147483647 ? id : null;
}

function respondToWriteError(res, error, action) {
  const databaseError = error.meta?.driverAdapterError?.cause;
  const databaseCode = databaseError?.originalCode ?? error.meta?.code;
  const message = databaseError?.originalMessage ?? error.meta?.message ?? '';
  if (action !== 'create' && databaseCode === 'P0001' && message.includes('Feedback not found')) {
    return res.status(404).json({ success: false, message: 'Review not found.' });
  }
  if (action === 'create') {
    if (databaseCode === '23505' || (databaseCode === 'P0001' && message.includes('already exists'))) {
      return res.status(409).json({ success: false, message: 'You already reviewed this order item.' });
    }
    if (databaseCode === 'P0001') {
      return res.status(422).json({ success: false, message: 'Choose an item from one of your completed orders for this product.' });
    }
  }
  console.error('Error saving feedback:', error);
  return res.status(500).json({ success: false, message: 'Could not save your review changes.' });
}

async function writeReview(req, res, action) {
  const memberId = req.session.userId;
  const { productId, orderItemId, rating, comment } = req.body ?? {};
  const feedbackId = parseId(req.params.feedbackId);
  if (action === 'create' ? !parseId(productId) || !parseId(orderItemId) : !feedbackId) {
    return res.status(400).json({ success: false, message: 'Invalid review or order item ID.' });
  }
  if (action !== 'delete' && (
    !Number.isInteger(rating) || rating < 1 || rating > 5 ||
    (comment != null && typeof comment !== 'string')
  )) {
    return res.status(400).json({ success: false, message: 'Choose a rating from 1 to 5 and enter an optional comment.' });
  }

  try {
    const reviewComment = typeof comment === 'string' ? comment.trim() || null : null;
    if (action === 'create') {
      const id = await Feedback.createReview(memberId, Number(productId), Number(orderItemId), rating, reviewComment);
      return res.status(201).json({ success: true, feedbackId: id });
    }
    if (action === 'update') {
      await Feedback.updateReview(memberId, feedbackId, rating, reviewComment);
    } else {
      await Feedback.deleteReview(memberId, feedbackId);
    }
    return res.json({ success: true, feedbackId });
  } catch (error) {
    return respondToWriteError(res, error, action);
  }
}

const feedbackController = {
  async getMemberReviews(req, res) {
    try {
      const feedback = await Feedback.getMemberReviews(req.session.userId);
      return res.json({ success: true, feedback });
    } catch (error) {
      console.error('Error fetching member feedback:', error);
      return res.status(500).json({ success: false, message: 'Could not load your reviews.' });
    }
  },

  async getEligibleItems(req, res) {
    const productId = parseId(req.params.productId);
    if (!productId) {
      return res.status(400).json({ success: false, message: 'Invalid product ID.' });
    }
    try {
      const items = await Feedback.getEligibleItems(req.session.userId, productId);
      return res.json({ success: true, items });
    } catch (error) {
      console.error('Error fetching eligible review items:', error);
      return res.status(500).json({ success: false, message: 'Could not load your eligible orders.' });
    }
  },

  createReview(req, res) {
    return writeReview(req, res, 'create');
  },

  updateReview(req, res) {
    return writeReview(req, res, 'update');
  },

  deleteReview(req, res) {
    return writeReview(req, res, 'delete');
  },

  // GET /feedback/product/:productId
  async getFeedbackByProduct(req, res) {
    try {
      const { productId } = req.params;

      if (!productId || isNaN(productId)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid product ID'
        });
      }

      const feedback = await Feedback.getFeedbackByProductId(parseInt(productId));

      res.json({
        success: true,
        feedback
      });

    } catch (error) {
      console.error('Error fetching product feedback:', error);

      res.status(500).json({
        success: false,
        message: 'Failed to retrieve feedback'
      });
    }
  },

  // Optional: GET /feedback?memberId=1&productId=3
  async getFeedback(req, res) {
    try {
      const {
        feedbackId,
        memberId,
        productId,
        orderItemId
      } = req.query;

      const feedback = await Feedback.getFeedback({
        feedbackId: feedbackId ? parseInt(feedbackId) : null,
        memberId: memberId ? parseInt(memberId) : null,
        productId: productId ? parseInt(productId) : null,
        orderItemId: orderItemId ? parseInt(orderItemId) : null
      });

      res.json({
        success: true,
        feedback
      });

    } catch (error) {
      console.error('Error fetching feedback:', error);

      res.status(500).json({
        success: false,
        message: 'Failed to retrieve feedback'
      });
    }
  }
};

export default feedbackController;
