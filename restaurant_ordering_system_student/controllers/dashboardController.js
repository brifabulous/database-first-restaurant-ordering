import { prisma } from '../config/prisma.js';

const sortFields = new Set(['order_id', 'customer', 'order_date', 'total_amount', 'status', 'total_items']);

function isDate(value) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value) || value.startsWith('0000')) {
        return false;
    }
    const date = new Date(value);
    return Number.isFinite(date.getTime()) && date.toISOString().slice(0, 10) === value;
}

export async function getDashboard(req, res) {
    const { start_date = '', end_date = '', category = '', sort_by = 'order_date', sort_order = 'DESC' } = req.query;
    const sortBy = sort_by === 'customer_name' ? 'customer' : sort_by;
    const sortOrder = typeof sort_order === 'string' ? sort_order.toUpperCase() : '';
    if ((start_date !== '' && !isDate(start_date)) || (end_date !== '' && !isDate(end_date))) {
        return res.status(400).json({ success: false, message: 'Enter valid start and end dates.' });
    }
    if (start_date && end_date && start_date > end_date) {
        return res.status(400).json({ success: false, message: 'Start date must be on or before the end date.' });
    }
    if (typeof category !== 'string' || !sortFields.has(sortBy) || !['ASC', 'DESC'].includes(sortOrder)) {
        return res.status(400).json({ success: false, message: 'Choose a valid category and sort option.' });
    }

    const productCategory = category.trim();
    try {
        const [orders, categories] = await Promise.all([
            prisma.$queryRaw`
                SELECT order_id, customer, order_date, total_amount, status, total_items::text, products
                FROM get_sale_order_summary(
                    ${start_date || null}::date, ${end_date || null}::date,
                    ${productCategory || null}::text, ${sortBy}::text, ${sortOrder}::text
                )
            `,
            prisma.$queryRaw`
                SELECT DISTINCT category FROM product
                WHERE category IS NOT NULL AND trim(category) <> ''
                ORDER BY category
            `
        ]);
        return res.json({
            success: true,
            orders,
            categories: categories.map(row => row.category),
            filters: { startDate: start_date, endDate: end_date, productCategory, sortBy, sortOrder },
            user: { name: req.session.userName }
        });
    } catch (error) {
        console.error('Error loading dashboard:', error);
        return res.status(500).json({ success: false, message: 'Could not load the order summary.' });
    }
}
