CREATE OR REPLACE FUNCTION get_sale_order_summary(
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL,
    p_product_category TEXT DEFAULT NULL,
    p_sort_by TEXT DEFAULT 'order_date',
    p_sort_order TEXT DEFAULT 'DESC'
)
RETURNS TABLE (
    order_id INT,
    customer VARCHAR,
    order_date TIMESTAMP,
    total_amount NUMERIC,
    status VARCHAR,
    total_items BIGINT,
    products TEXT,
    categories TEXT
    
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_sort_order TEXT;
    v_category TEXT;
BEGIN
    -- Normalize inputs
    v_sort_order := UPPER(p_sort_order);
    v_category := NULLIF(TRIM(p_product_category), '');

    -- Validate sort by
    IF p_sort_by NOT IN (
        'order_id',
        'customer',
        'order_date',
        'total_amount',
        'status',
        'total_items'
    ) THEN
        RAISE EXCEPTION 'Invalid sort field';
    END IF;

    -- Validate sort order
    IF v_sort_order NOT IN ('ASC', 'DESC') THEN
        RAISE EXCEPTION 'Invalid sort order. Use ASC or DESC';
    END IF;

    -- Validate date range
    IF p_start_date IS NOT NULL 
       AND p_end_date IS NOT NULL 
       AND p_start_date > p_end_date THEN
        RAISE EXCEPTION 'Start date cannot be later than end date';
    END IF;

    RETURN QUERY
    SELECT
        so.order_id,
        m.username AS customer,
        so.order_date,
        so.total_amount,
        so.status,
        SUM(soi.quantity) AS total_items,
        STRING_AGG(DISTINCT p.name, ', ' ORDER BY p.name) AS products,
        STRING_AGG(DISTINCT p.category, ', ' ORDER BY p.category) AS categories
    FROM sale_order so
    JOIN member m ON so.member_id = m.member_id
    JOIN sale_order_item soi ON so.order_id = soi.order_id
    JOIN product p ON soi.product_id = p.product_id
    WHERE
        (p_start_date IS NULL OR so.order_date::DATE >= p_start_date)
        AND (p_end_date IS NULL OR so.order_date::DATE <= p_end_date)
        AND (
            v_category IS NULL
            OR v_category = 'All Categories'
            OR p.category = v_category
        )
    GROUP BY
        so.order_id,
        m.username,
        so.order_date,
        so.total_amount,
        so.status
    ORDER BY
        -- dynamic sorting
        CASE WHEN p_sort_by = 'order_id' AND v_sort_order = 'ASC' THEN so.order_id END ASC,
        CASE WHEN p_sort_by = 'order_id' AND v_sort_order = 'DESC' THEN so.order_id END DESC,

        CASE WHEN p_sort_by = 'customer' AND v_sort_order = 'ASC' THEN m.username END ASC,
        CASE WHEN p_sort_by = 'customer' AND v_sort_order = 'DESC' THEN m.username END DESC,

        CASE WHEN p_sort_by = 'order_date' AND v_sort_order = 'ASC' THEN so.order_date END ASC,
        CASE WHEN p_sort_by = 'order_date' AND v_sort_order = 'DESC' THEN so.order_date END DESC,

        CASE WHEN p_sort_by = 'total_amount' AND v_sort_order = 'ASC' THEN so.total_amount END ASC,
        CASE WHEN p_sort_by = 'total_amount' AND v_sort_order = 'DESC' THEN so.total_amount END DESC,

        CASE WHEN p_sort_by = 'status' AND v_sort_order = 'ASC' THEN so.status END ASC,
        CASE WHEN p_sort_by = 'status' AND v_sort_order = 'DESC' THEN so.status END DESC,

        CASE WHEN p_sort_by = 'total_items' AND v_sort_order = 'ASC' THEN SUM(soi.quantity) END ASC,
        CASE WHEN p_sort_by = 'total_items' AND v_sort_order = 'DESC' THEN SUM(soi.quantity) END DESC,

        so.order_id DESC;
END;
$$;