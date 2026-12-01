const orderTemplate = document.getElementById('order-card');
const itemTemplate = document.getElementById('order-item');
const ordersStatus = document.getElementById('orders-status');

async function orderRequest(path, options = {}) {
    const response = await fetch(path, {
        ...options,
        headers: { Accept: 'application/json', ...options.headers }
    });
    if (response.status === 401) {
        window.location.assign('/login');
        throw new Error('Please sign in again.');
    }
    const data = await response.json();
    if (!response.ok) throw new Error(data.message);
    return data;
}

function renderItem(item, orderStatus) {
    const row = itemTemplate.content.firstElementChild.cloneNode(true);
    const product = row.querySelector('.order-product');
    product.textContent = item.product?.name ?? 'Product unavailable';
    if (item.product_id) product.href = '/member/product-detail?id=' + item.product_id;
    row.querySelector('.order-quantity').textContent = '× ' + item.quantity;

    const status = row.querySelector('.item-review-status');
    const review = row.querySelector('.item-review');
    const manage = row.querySelector('.item-manage-reviews');
    if (item.feedback.length) {
        status.textContent = 'Already reviewed.';
        manage.hidden = false;
    } else if (orderStatus === 'COMPLETED' && item.product_id) {
        review.hidden = false;
        const form = review.querySelector('form');
        form.addEventListener('submit', async event => {
            event.preventDefault();
            const button = form.querySelector('button');
            if (button.disabled) return;
            button.disabled = true;
            status.textContent = '';
            try {
                await orderRequest('/feedback', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        productId: item.product_id,
                        orderItemId: item.order_item_id,
                        rating: Number(form.elements.rating.value),
                        comment: form.elements.comment.value
                    })
                });
                review.hidden = true;
                manage.hidden = false;
                status.textContent = 'Review posted.';
            } catch (error) {
                status.textContent = error.message || 'Could not post your review.';
            } finally {
                button.disabled = false;
            }
        });
    }
    return row;
}

function renderOrder(order) {
    const card = orderTemplate.content.firstElementChild.cloneNode(true);
    const status = card.querySelector('.order-status');
    const badgeColors = { COMPLETED: 'success', CANCELLED: 'secondary', PACKING: 'warning text-dark' };
    status.className = 'order-status badge bg-' + (badgeColors[order.status] ?? 'secondary');
    status.textContent = order.status;
    card.querySelector('.order-title').textContent = 'Order #' + order.order_id;

    const date = order.order_date?.slice(0, 10);
    const amount = '$' + Number(order.total_amount).toFixed(2);
    const summary = [date, amount].filter(Boolean);
    if (order.status === 'PACKING') summary.push('Reviews open after the order is completed.');
    card.querySelector('.order-summary').textContent = summary.join(' · ');
    card.querySelector('.order-items').append(...order.sale_order_item.map(item => renderItem(item, order.status)));
    return card;
}

orderRequest('/api/orders/mine').then(({ orders }) => {
    ordersStatus.textContent = orders.length ? '' : 'You have no orders yet.';
    document.getElementById('orders').append(...orders.map(renderOrder));
}).catch(error => {
    ordersStatus.textContent = error.message || 'Could not load your orders.';
});
