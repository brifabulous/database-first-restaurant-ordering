import { prisma } from '../config/prisma.js';

export default class Feedback {
    static async getFeedback({
        feedbackId = null,
        memberId = null,
        productId = null,
        orderItemId = null
    } = {}) {
        return prisma.$queryRaw`
            SELECT *
            FROM get_feedback(
                ${feedbackId}::integer,
                ${memberId}::integer,
                ${productId}::integer,
                ${orderItemId}::integer
            )
        `;
    }

    static async getFeedbackByProductId(productId) {
        return this.getFeedback({ productId });
    }

    static getMemberReviews(memberId) {
        return prisma.$queryRaw`
            SELECT review.*, product.name AS product_name
            FROM get_feedback(p_member_id := ${memberId}::integer) AS review
            JOIN product USING (product_id)
            ORDER BY review.created_at DESC, review.feedback_id DESC
        `;
    }

    static getEligibleItems(memberId, productId) {
        return prisma.$queryRaw`
            SELECT item.order_item_id, orders.order_id, orders.order_date
            FROM sale_order_item AS item
            JOIN sale_order AS orders USING (order_id)
            WHERE orders.member_id = ${memberId}
                AND orders.status = 'COMPLETED'
                AND item.product_id = ${productId}
                AND NOT EXISTS (
                    SELECT 1 FROM feedback
                    WHERE feedback.member_id = orders.member_id
                        AND feedback.order_item_id = item.order_item_id
                )
            ORDER BY orders.order_date DESC, item.order_item_id DESC
        `;
    }

    static async createReview(memberId, productId, orderItemId, rating, comment) {
        const [result] = await prisma.$queryRaw`
            CALL create_feedback(
                ${memberId}::integer, ${productId}::integer, ${orderItemId}::integer,
                ${rating}::integer, ${comment}::text, NULL, NULL
            )
        `;
        return result.p_feedback_id;
    }

    static async updateReview(memberId, feedbackId, rating, comment) {
        await prisma.$queryRaw`
            CALL update_feedback(
                ${feedbackId}::integer, ${memberId}::integer,
                ${rating}::integer, ${comment}::text, NULL, NULL
            )
        `;
    }

    static async deleteReview(memberId, feedbackId) {
        await prisma.$queryRaw`
            CALL delete_feedback(${feedbackId}::integer, ${memberId}::integer, NULL, NULL)
        `;
    }
}
