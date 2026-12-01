-- create_response
CREATE OR REPLACE PROCEDURE create_response(
    IN p_feedback_id INT,
    IN p_member_id INT,
    IN p_content TEXT,
    OUT p_response_id INT,
    OUT p_message TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_feedback_author_id INT;
    v_content TEXT;
BEGIN
    -- Clean input
    v_content := trim(p_content);

    -- Validate content
    IF v_content IS NULL OR length(v_content) = 0 THEN
        RAISE EXCEPTION 'Response content cannot be empty';
    END IF;

    -- Check member exists
    IF NOT EXISTS (
        SELECT 1
        FROM member m
        WHERE m.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Member does not exist';
    END IF;

    -- Check feedback exists and get feedback author
    SELECT f.member_id
    INTO v_feedback_author_id
    FROM feedback f
    WHERE f.feedback_id = p_feedback_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Feedback does not exist';
    END IF;

    -- Business rule: cannot respond to own feedback
    IF v_feedback_author_id = p_member_id THEN
        RAISE EXCEPTION 'You cannot respond to your own feedback';
    END IF;

    -- (OPTIONAL) Prevent duplicate responses
    -- Uncomment if needed
    /*
    IF EXISTS (
        SELECT 1 FROM response r
        WHERE r.feedback_id = p_feedback_id
        AND r.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'You have already responded to this feedback';
    END IF;
    */

    -- Insert response procedure
    INSERT INTO response (
        feedback_id,
        member_id,
        content
    )
    VALUES (
        p_feedback_id,
        p_member_id,
        v_content
    )
    RETURNING response_id INTO p_response_id;

    p_message := 'Response created successfully';
END;
$$;

--test create_response procedure
CALL create_response(
    1,                          -- feedback_id
    2,                          -- member_id (must NOT be feedback owner)
    'Thanks for your review!',  -- content
    NULL,
    NULL
);

--read get_response function
CREATE OR REPLACE FUNCTION get_response(
    p_response_id INT DEFAULT NULL,
    p_feedback_id INT DEFAULT NULL,
    p_member_id INT DEFAULT NULL
)
RETURNS TABLE (
    response_id INT,
    feedback_id INT,
    member_id INT,
    username VARCHAR,
    content TEXT,
    created_at TIMESTAMP
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        r.response_id,
        r.feedback_id,
        r.member_id,
        m.username,
        r.content,
        r.created_at
    FROM response r
    JOIN member m
        ON r.member_id = m.member_id
    WHERE
        (p_response_id IS NULL OR r.response_id = p_response_id)
        AND (p_feedback_id IS NULL OR r.feedback_id = p_feedback_id)
        AND (p_member_id IS NULL OR r.member_id = p_member_id)
    ORDER BY r.created_at ASC;
END;
$$;

--delete_response procedure
CREATE OR REPLACE PROCEDURE delete_response(
    IN p_response_id INT,
    IN p_member_id INT,
    OUT p_deleted_response_id INT,
    OUT p_message TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Check response exists and belongs to member
    IF NOT EXISTS (
        SELECT 1
        FROM response r
        WHERE r.response_id = p_response_id
        AND r.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Response not found or you are not allowed to delete it';
    END IF;

    -- Delete response
    DELETE FROM response
    WHERE response_id = p_response_id
    AND member_id = p_member_id;

    -- Return result
    p_deleted_response_id := p_response_id;
    p_message := 'Response deleted successfully';
END;
$$;


--test delete_response procedure
CALL delete_response(
    1,   -- response_id
    2,   -- member_id
    NULL,
    NULL
);