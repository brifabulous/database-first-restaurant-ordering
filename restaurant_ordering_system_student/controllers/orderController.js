import { prisma } from '../config/prisma.js';

export async function getMemberOrders(req, res) {
    const memberId = req.session.userId;
    try {
        const orders = await prisma.sale_order.findMany({
            where: { member_id: memberId },
            orderBy: [{ order_date: 'desc' }, { order_id: 'desc' }],
            select: {
                order_id: true,
                order_date: true,
                status: true,
                total_amount: true,
                sale_order_item: {
                    orderBy: { order_item_id: 'asc' },
                    select: {
                        order_item_id: true,
                        product_id: true,
                        quantity: true,
                        product: { select: { name: true } },
                        feedback: {
                            where: { member_id: memberId },
                            select: { feedback_id: true }
                        }
                    }
                }
            }
        });
        res.set('Cache-Control', 'no-store');
        return res.json({ success: true, orders });
    } catch (error) {
        console.error('Error loading member orders:', error);
        return res.status(500).json({ success: false, message: 'Could not load your orders.' });
    }
}
