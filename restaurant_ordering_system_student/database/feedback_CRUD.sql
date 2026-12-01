--create_feedback procedure
CREATE OR REPLACE PROCEDURE create_feedback(
    IN p_member_id INT,
    IN p_product_id INT,
    IN p_order_item_id INT,
    IN p_rating INT,
    IN p_comment TEXT,
    OUT p_feedback_id INT,
    OUT p_message TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_member_id INT;
    v_order_status VARCHAR(20);
    v_item_product_id INT;
BEGIN
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5';
    END IF;

    IF p_comment IS NOT NULL AND length(trim(p_comment)) = 0 THEN
        RAISE EXCEPTION 'Comment cannot be empty';
    END IF;

    SELECT so.member_id, so.status, soi.product_id
    INTO v_order_member_id, v_order_status, v_item_product_id
    FROM sale_order_item soi
    JOIN sale_order so ON soi.order_id = so.order_id
    WHERE soi.order_item_id = p_order_item_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order item does not exist';
    END IF;

    IF v_order_member_id <> p_member_id THEN
        RAISE EXCEPTION 'You can only review items from your own orders';
    END IF;

    IF v_order_status <> 'COMPLETED' THEN
        RAISE EXCEPTION 'Feedback can only be submitted for completed orders';
    END IF;

    IF v_item_product_id <> p_product_id THEN
        RAISE EXCEPTION 'Product does not match the ordered item';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM feedback f
        WHERE f.member_id = p_member_id
        AND f.order_item_id = p_order_item_id
    ) THEN
        RAISE EXCEPTION 'Feedback already exists for this ordered item';
    END IF;

    INSERT INTO feedback (
        member_id,
        product_id,
        order_item_id,
        rating,
        comment
    )
    VALUES (
        p_member_id,
        p_product_id,
        p_order_item_id,
        p_rating,
        p_comment
    )
    RETURNING feedback_id INTO p_feedback_id;

    p_message := 'Feedback created successfully';
END;
$$;

--test create_feedback procedure
CALL create_feedback(
    3, --member_id
    3, --product_id
    3, --order_item_id
    4, --rating
    'The food was tasty and served hot.', --comment
    NULL,
    NULL
);

--read get_feedback function
CREATE OR REPLACE FUNCTION get_feedback(
    p_feedback_id INT DEFAULT NULL,
    p_member_id INT DEFAULT NULL,
    p_product_id INT DEFAULT NULL,
    p_order_item_id INT DEFAULT NULL
)
RETURNS TABLE (
    feedback_id INT,
    username VARCHAR,
    product_id INT,
    order_item_id INT,
    rating INT,
    comment TEXT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        f.feedback_id,
        m.username,
        f.product_id,
        f.order_item_id,
        f.rating,
        f.comment,
        f.created_at,
        f.updated_at
    FROM feedback f
    JOIN member m ON f.member_id = m.member_id
    WHERE 
        (p_feedback_id IS NULL OR f.feedback_id = p_feedback_id)
        AND (p_member_id IS NULL OR f.member_id = p_member_id)
        AND (p_product_id IS NULL OR f.product_id = p_product_id)
        AND (p_order_item_id IS NULL OR f.order_item_id = p_order_item_id)
    ORDER BY f.created_at DESC;
END;
$$;

--test read get_feedback function
SELECT *
FROM get_feedback();

--update_feedback procedure
CREATE OR REPLACE PROCEDURE update_feedback(
    IN p_feedback_id INT,
    IN p_member_id INT,
    IN p_rating INT,
    IN p_comment TEXT,
    OUT p_out_feedback_id INT,
    OUT p_message TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    --validate rating
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5';
    END IF;

    --validate comment
    IF p_comment IS NOT NULL AND length(trim(p_comment)) = 0 THEN
        RAISE EXCEPTION 'Comment cannot be empty';
    END IF;

    --check if feedback exists and belongs to member
    IF NOT EXISTS (
        SELECT 1
        FROM feedback f
        WHERE f.feedback_id = p_feedback_id
        AND f.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found or you are not allowed to update it';
    END IF;

    --update feedback
    UPDATE feedback f
    SET rating = p_rating,
        comment = p_comment,
        updated_at = CURRENT_TIMESTAMP
    WHERE f.feedback_id = p_feedback_id
    AND f.member_id = p_member_id;

    -- assign and set OUT values
    p_out_feedback_id := p_feedback_id;
    p_message := 'Feedback updated successfully';
END;
$$;

--test update_feedback procedure
CALL update_feedback(
    1, --feedback_id
    3, --member_id
    1, --rating
    'The food was tastys and served hot.', --comment
    NULL,
    NULL
);

--delete_feedback procedure
CREATE OR REPLACE PROCEDURE delete_feedback(
    IN p_feedback_id INT,
    IN p_member_id INT,
    OUT p_out_feedback_id INT,
    OUT p_message TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    --Check if feedback exists and belongs to the member
    IF NOT EXISTS (
        SELECT 1
        FROM feedback f
        WHERE f.feedback_id = p_feedback_id
        AND f.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found or you are not allowed to delete it';
    END IF;

    --Delete the feedback
    DELETE FROM feedback
    WHERE feedback_id = p_feedback_id
    AND member_id = p_member_id;

    --Return result
    p_out_feedback_id := p_feedback_id;
    p_message := 'Feedback deleted successfully';
END;
$$;

--test delete_feedback procedure
CALL delete_feedback(
    1,  --feedback_id
    3,  --member_id
    NULL,
    NULL
);