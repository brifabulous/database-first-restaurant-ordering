document.addEventListener('DOMContentLoaded', async () => {
    const form = document.getElementById('filter-form');
    const status = document.getElementById('dashboard-status');
    const params = new URLSearchParams(window.location.search);

    for (const field of ['start_date', 'end_date', 'sort_by', 'sort_order']) {
        const value = params.get(field);
        if (value && (field.endsWith('_date') || [...form.elements[field].options].some(option => option.value === value))) {
            form.elements[field].value = value;
        }
    }

    try {
        const response = await fetch('/api/dashboard?' + params, {
            headers: { Accept: 'application/json' }
        });
        if (response.status === 401) {
            window.location.assign('/login');
            return;
        }
        const data = await response.json();
        if (!response.ok) throw new Error(data.message);

        const { filters, categories, orders } = data;
        const category = form.elements.category;
        if (filters.productCategory && !categories.includes(filters.productCategory)) {
            categories.push(filters.productCategory);
        }
        category.append(...categories.map(name => new Option(name, name)));
        category.value = filters.productCategory;
        form.elements.sort_by.value = filters.sortBy;
        form.elements.sort_order.value = filters.sortOrder;
        document.getElementById('user-welcome').textContent = 'Welcome, ' + data.user.name;
        document.getElementById('order-summary-title').textContent =
            'Order Summary (' + orders.length + (orders.length === 1 ? ' order)' : ' orders)');
        document.getElementById('category-note').hidden = !filters.productCategory || filters.productCategory === 'All Categories';
        document.getElementById('orders-table-container').hidden = orders.length === 0;
        status.textContent = orders.length ? '' : 'No orders found matching the current filters.';
        document.getElementById('orders-tbody').append(...orders.map(createOrderRow));
    } catch (error) {
        status.classList.add('text-danger');
        status.textContent = error.message || 'Could not load the order summary.';
    }
});

function createOrderRow(order) {
    const row = document.createElement('tr');
    const date = order.order_date ? order.order_date.slice(0, 10) : '—';
    const badge = document.createElement('span');
    const colors = { COMPLETED: 'success', CANCELLED: 'danger', PACKING: 'warning text-dark' };
    badge.className = 'badge bg-' + (colors[order.status] ?? 'secondary');
    badge.textContent = order.status;

    for (const value of ['#' + order.order_id, order.customer, date, '$' + Number(order.total_amount).toFixed(2)]) {
        row.insertCell().textContent = value;
    }
    row.insertCell().append(badge);
    row.insertCell().textContent = order.total_items;
    row.insertCell().textContent = order.products;
    return row;
}
