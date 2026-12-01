--
-- PostgreSQL database dump
--

\restrict BwCZWinMhwMXffuU4u6YF9v5Ng7TJRZmR0COlUxxTuIWbqlrn0txMUxX9dYMrKA

-- Dumped from database version 18.4
-- Dumped by pg_dump version 18.4

-- Started on 2026-08-15 18:17:07

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 244 (class 1255 OID 16798)
-- Name: create_feedback(integer, integer, integer, integer, text); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.create_feedback(IN p_member_id integer, IN p_product_id integer, IN p_order_item_id integer, IN p_rating integer, IN p_comment text, OUT p_feedback_id integer, OUT p_message text)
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


--
-- TOC entry 258 (class 1255 OID 16804)
-- Name: create_response(integer, integer, text); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.create_response(IN p_feedback_id integer, IN p_member_id integer, IN p_content text, OUT p_response_id integer, OUT p_message text)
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

    -- Insert response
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


--
-- TOC entry 242 (class 1255 OID 16800)
-- Name: delete_feedback(integer, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.delete_feedback(IN p_feedback_id integer, IN p_member_id integer, OUT p_out_feedback_id integer, OUT p_message text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check if feedback exists and belongs to the member
    IF NOT EXISTS (
        SELECT 1
        FROM feedback f
        WHERE f.feedback_id = p_feedback_id
        AND f.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found or you are not allowed to delete it';
    END IF;

    -- Delete the feedback
    DELETE FROM feedback
    WHERE feedback_id = p_feedback_id
    AND member_id = p_member_id;

    -- Return result
    p_out_feedback_id := p_feedback_id;
    p_message := 'Feedback deleted successfully';
END;
$$;


--
-- TOC entry 243 (class 1255 OID 16807)
-- Name: delete_response(integer, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.delete_response(IN p_response_id integer, IN p_member_id integer, OUT p_deleted_response_id integer, OUT p_message text)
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


--
-- TOC entry 257 (class 1255 OID 16803)
-- Name: get_feedback(integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_feedback(p_feedback_id integer DEFAULT NULL::integer, p_member_id integer DEFAULT NULL::integer, p_product_id integer DEFAULT NULL::integer, p_order_item_id integer DEFAULT NULL::integer) RETURNS TABLE(feedback_id integer, username character varying, product_id integer, order_item_id integer, rating integer, comment text, created_at timestamp without time zone, updated_at timestamp without time zone)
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


--
-- TOC entry 259 (class 1255 OID 16806)
-- Name: get_response(integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_response(p_response_id integer DEFAULT NULL::integer, p_feedback_id integer DEFAULT NULL::integer, p_member_id integer DEFAULT NULL::integer) RETURNS TABLE(response_id integer, feedback_id integer, member_id integer, username character varying, content text, created_at timestamp without time zone)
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


--
-- TOC entry 260 (class 1255 OID 16808)
-- Name: get_sale_order_summary(date, date, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_sale_order_summary(p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date, p_product_category text DEFAULT NULL::text, p_sort_by text DEFAULT 'order_date'::text, p_sort_order text DEFAULT 'DESC'::text) RETURNS TABLE(order_id integer, customer character varying, order_date timestamp without time zone, total_amount numeric, status character varying, total_items bigint, products text, categories text)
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


--
-- TOC entry 261 (class 1255 OID 28814)
-- Name: place_orders(integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.place_orders(IN p_member_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE

    cart_item_record RECORD;

    v_order_id INTEGER := NULL;

    v_item_subtotal NUMERIC(10, 2);

    v_order_total NUMERIC(10, 2) := 0;

BEGIN

    -- ========================================
    -- Process every item in the member's cart
    -- ========================================

    FOR cart_item_record IN
        SELECT
            ci.cart_item_id,
            ci.cart_id,
            ci.product_id,
            ci.quantity,
            ci.unit_price,
            p.is_available
        FROM cart_item ci
        JOIN cart c
            ON ci.cart_id = c.cart_id
        JOIN product p
            ON ci.product_id = p.product_id
        WHERE c.member_id = p_member_id
        ORDER BY ci.cart_item_id
    LOOP

        -- ========================================
        -- Check product availability
        -- ========================================

        IF cart_item_record.is_available = FALSE THEN

            RAISE NOTICE
                'Product % is unavailable. Skipping cart item %.',
                cart_item_record.product_id,
                cart_item_record.cart_item_id;

            CONTINUE;

        END IF;


        -- ========================================
        -- Calculate item subtotal
        -- ========================================

        v_item_subtotal :=
            ROUND(
                cart_item_record.unit_price
                * cart_item_record.quantity,
                2
            );


        -- ========================================
        -- Create Sale Order
        --
        -- Only create an order when the first
        -- available cart item is encountered.
        -- ========================================

        IF v_order_id IS NULL THEN

            INSERT INTO sale_order (
                member_id,
                order_date,
                total_amount,
                status
            )
            VALUES (
                p_member_id,
                NOW(),
                0.00,
                'PACKING'
            )
            RETURNING order_id
            INTO v_order_id;

            v_order_total := 0.00;

        END IF;


        -- ========================================
        -- Create Sale Order Item
        -- ========================================

        INSERT INTO sale_order_item (
            order_id,
            product_id,
            quantity,
            unit_price,
            subtotal
        )
        VALUES (
            v_order_id,
            cart_item_record.product_id,
            cart_item_record.quantity,
            cart_item_record.unit_price,
            v_item_subtotal
        );


        -- ========================================
        -- Add item subtotal to order total
        -- ========================================

        v_order_total :=
            ROUND(
                v_order_total + v_item_subtotal,
                2
            );


        -- ========================================
        -- Update Sale Order Total
        -- ========================================

        UPDATE sale_order
        SET total_amount = v_order_total
        WHERE order_id = v_order_id;


        -- ========================================
        -- Remove processed item from cart
        -- ========================================

        DELETE FROM cart_item
        WHERE cart_item_id = cart_item_record.cart_item_id;


        -- ========================================
        -- COMMIT THIS ITEM
        --
        -- This is important:
        -- If a later item is unavailable, or
        -- another item fails, this item remains
        -- successfully processed.
        -- ========================================

        COMMIT;

    END LOOP;


    -- ========================================
    -- Finish
    -- ========================================

    IF v_order_id IS NOT NULL THEN

        RAISE NOTICE
            'Order % successfully processed for member %.',
            v_order_id,
            p_member_id;

    ELSE

        RAISE NOTICE
            'No available products were found in the cart for member %.',
            p_member_id;

    END IF;

END;
$$;


--
-- TOC entry 256 (class 1255 OID 16799)
-- Name: update_feedback(integer, integer, integer, text); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.update_feedback(IN p_feedback_id integer, IN p_member_id integer, IN p_rating integer, IN p_comment text, OUT p_out_feedback_id integer, OUT p_message text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5';
    END IF;

    IF p_comment IS NOT NULL AND length(trim(p_comment)) = 0 THEN
        RAISE EXCEPTION 'Comment cannot be empty';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM feedback f
        WHERE f.feedback_id = p_feedback_id
        AND f.member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found or you are not allowed to update it';
    END IF;

    UPDATE feedback f
    SET rating = p_rating,
        comment = p_comment,
        updated_at = CURRENT_TIMESTAMP
    WHERE f.feedback_id = p_feedback_id
    AND f.member_id = p_member_id;

    -- assign OUT values
    p_out_feedback_id := p_feedback_id;
    p_message := 'Feedback updated successfully';
END;
$$;


--
-- TOC entry 232 (class 1259 OID 26634)
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- TOC entry 234 (class 1259 OID 26935)
-- Name: cart; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cart (
    cart_id integer NOT NULL,
    member_id integer NOT NULL,
    created_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- TOC entry 233 (class 1259 OID 26934)
-- Name: cart_cart_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cart_cart_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5154 (class 0 OID 0)
-- Dependencies: 233
-- Name: cart_cart_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cart_cart_id_seq OWNED BY public.cart.cart_id;


--
-- TOC entry 236 (class 1259 OID 27263)
-- Name: cart_item; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cart_item (
    cart_item_id integer NOT NULL,
    cart_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer NOT NULL,
    unit_price numeric(10,2) NOT NULL,
    created_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- TOC entry 235 (class 1259 OID 27262)
-- Name: cart_item_cart_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cart_item_cart_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5155 (class 0 OID 0)
-- Dependencies: 235
-- Name: cart_item_cart_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cart_item_cart_item_id_seq OWNED BY public.cart_item.cart_item_id;


--
-- TOC entry 238 (class 1259 OID 28768)
-- Name: discount; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discount (
    discount_id integer NOT NULL,
    name character varying(100) NOT NULL,
    description text,
    discount_type character varying(30) NOT NULL,
    discount_value numeric(10,2),
    is_stackable boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    start_date timestamp(6) without time zone,
    end_date timestamp(6) without time zone
);


--
-- TOC entry 237 (class 1259 OID 28767)
-- Name: discount_discount_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.discount_discount_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5156 (class 0 OID 0)
-- Dependencies: 237
-- Name: discount_discount_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.discount_discount_id_seq OWNED BY public.discount.discount_id;


--
-- TOC entry 241 (class 1259 OID 28792)
-- Name: discount_product; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discount_product (
    discount_id integer NOT NULL,
    product_id integer NOT NULL
);


--
-- TOC entry 240 (class 1259 OID 28784)
-- Name: discount_rule; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discount_rule (
    rule_id integer NOT NULL,
    discount_id integer NOT NULL,
    minimum_quantity integer,
    minimum_cart_value numeric(10,2),
    discount_percentage numeric(5,2),
    discount_amount numeric(10,2),
    delivery_fee numeric(10,2)
);


--
-- TOC entry 239 (class 1259 OID 28783)
-- Name: discount_rule_rule_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.discount_rule_rule_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5157 (class 0 OID 0)
-- Dependencies: 239
-- Name: discount_rule_rule_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.discount_rule_rule_id_seq OWNED BY public.discount_rule.rule_id;


--
-- TOC entry 229 (class 1259 OID 16736)
-- Name: feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feedback (
    feedback_id integer NOT NULL,
    member_id integer NOT NULL,
    product_id integer NOT NULL,
    order_item_id integer NOT NULL,
    rating integer NOT NULL,
    comment text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_feedback_comment_not_empty CHECK (((comment IS NULL) OR (length(TRIM(BOTH FROM comment)) > 0))),
    CONSTRAINT chk_feedback_rating CHECK (((rating >= 1) AND (rating <= 5)))
);


--
-- TOC entry 228 (class 1259 OID 16735)
-- Name: feedback_feedback_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.feedback_feedback_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5158 (class 0 OID 0)
-- Dependencies: 228
-- Name: feedback_feedback_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.feedback_feedback_id_seq OWNED BY public.feedback.feedback_id;


--
-- TOC entry 219 (class 1259 OID 16647)
-- Name: member; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member (
    member_id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    password_hash character varying(255) NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 220 (class 1259 OID 16659)
-- Name: member_member_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_member_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5159 (class 0 OID 0)
-- Dependencies: 220
-- Name: member_member_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_member_id_seq OWNED BY public.member.member_id;


--
-- TOC entry 221 (class 1259 OID 16660)
-- Name: member_role; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_role (
    member_id integer NOT NULL,
    role character varying(20) NOT NULL,
    CONSTRAINT member_role_role_check CHECK (((role)::text = ANY (ARRAY[('ADMIN'::character varying)::text, ('USER'::character varying)::text])))
);


--
-- TOC entry 222 (class 1259 OID 16666)
-- Name: product; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product (
    product_id integer NOT NULL,
    name character varying(100) NOT NULL,
    description text,
    price numeric(10,2) NOT NULL,
    category character varying(50),
    is_available boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 223 (class 1259 OID 16676)
-- Name: product_product_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.product_product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5160 (class 0 OID 0)
-- Dependencies: 223
-- Name: product_product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.product_product_id_seq OWNED BY public.product.product_id;


--
-- TOC entry 231 (class 1259 OID 16770)
-- Name: response; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.response (
    response_id integer NOT NULL,
    feedback_id integer NOT NULL,
    member_id integer NOT NULL,
    content text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_response_content_not_empty CHECK ((length(TRIM(BOTH FROM content)) > 0))
);


--
-- TOC entry 230 (class 1259 OID 16769)
-- Name: response_response_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.response_response_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5161 (class 0 OID 0)
-- Dependencies: 230
-- Name: response_response_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.response_response_id_seq OWNED BY public.response.response_id;


--
-- TOC entry 224 (class 1259 OID 16677)
-- Name: sale_order; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order (
    order_id integer NOT NULL,
    member_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    total_amount numeric(10,2) NOT NULL,
    status character varying(20) NOT NULL,
    delivery_address text,
    CONSTRAINT sale_order_status_check CHECK (((status)::text = ANY (ARRAY[('COMPLETED'::character varying)::text, ('CANCELLED'::character varying)::text, ('PACKING'::character varying)::text])))
);


--
-- TOC entry 225 (class 1259 OID 16687)
-- Name: sale_order_item; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order_item (
    order_item_id integer NOT NULL,
    order_id integer,
    product_id integer,
    quantity integer NOT NULL,
    unit_price numeric(10,2) NOT NULL,
    subtotal numeric(10,2) NOT NULL,
    CONSTRAINT sale_order_item_quantity_check CHECK ((quantity > 0))
);


--
-- TOC entry 226 (class 1259 OID 16695)
-- Name: sale_order_item_order_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_item_order_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5162 (class 0 OID 0)
-- Dependencies: 226
-- Name: sale_order_item_order_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_item_order_item_id_seq OWNED BY public.sale_order_item.order_item_id;


--
-- TOC entry 227 (class 1259 OID 16696)
-- Name: sale_order_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5163 (class 0 OID 0)
-- Dependencies: 227
-- Name: sale_order_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_order_id_seq OWNED BY public.sale_order.order_id;


--
-- TOC entry 4937 (class 2604 OID 26938)
-- Name: cart cart_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart ALTER COLUMN cart_id SET DEFAULT nextval('public.cart_cart_id_seq'::regclass);


--
-- TOC entry 4940 (class 2604 OID 27266)
-- Name: cart_item cart_item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item ALTER COLUMN cart_item_id SET DEFAULT nextval('public.cart_item_cart_item_id_seq'::regclass);


--
-- TOC entry 4943 (class 2604 OID 28771)
-- Name: discount discount_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount ALTER COLUMN discount_id SET DEFAULT nextval('public.discount_discount_id_seq'::regclass);


--
-- TOC entry 4946 (class 2604 OID 28787)
-- Name: discount_rule rule_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule ALTER COLUMN rule_id SET DEFAULT nextval('public.discount_rule_rule_id_seq'::regclass);


--
-- TOC entry 4930 (class 2604 OID 16739)
-- Name: feedback feedback_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback ALTER COLUMN feedback_id SET DEFAULT nextval('public.feedback_feedback_id_seq'::regclass);


--
-- TOC entry 4922 (class 2604 OID 16697)
-- Name: member member_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member ALTER COLUMN member_id SET DEFAULT nextval('public.member_member_id_seq'::regclass);


--
-- TOC entry 4924 (class 2604 OID 16698)
-- Name: product product_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product ALTER COLUMN product_id SET DEFAULT nextval('public.product_product_id_seq'::regclass);


--
-- TOC entry 4933 (class 2604 OID 16773)
-- Name: response response_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response ALTER COLUMN response_id SET DEFAULT nextval('public.response_response_id_seq'::regclass);


--
-- TOC entry 4927 (class 2604 OID 16699)
-- Name: sale_order order_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order ALTER COLUMN order_id SET DEFAULT nextval('public.sale_order_order_id_seq'::regclass);


--
-- TOC entry 4929 (class 2604 OID 16700)
-- Name: sale_order_item order_item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item ALTER COLUMN order_item_id SET DEFAULT nextval('public.sale_order_item_order_item_id_seq'::regclass);


--
-- TOC entry 4974 (class 2606 OID 26647)
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- TOC entry 4980 (class 2606 OID 27277)
-- Name: cart_item cart_item_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_pkey PRIMARY KEY (cart_item_id);


--
-- TOC entry 4977 (class 2606 OID 26946)
-- Name: cart cart_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_pkey PRIMARY KEY (cart_id);


--
-- TOC entry 4982 (class 2606 OID 28782)
-- Name: discount discount_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount
    ADD CONSTRAINT discount_pkey PRIMARY KEY (discount_id);


--
-- TOC entry 4986 (class 2606 OID 28798)
-- Name: discount_product discount_product_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_product
    ADD CONSTRAINT discount_product_pkey PRIMARY KEY (discount_id, product_id);


--
-- TOC entry 4984 (class 2606 OID 28791)
-- Name: discount_rule discount_rule_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule
    ADD CONSTRAINT discount_rule_pkey PRIMARY KEY (rule_id);


--
-- TOC entry 4968 (class 2606 OID 16753)
-- Name: feedback feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_pkey PRIMARY KEY (feedback_id);


--
-- TOC entry 4954 (class 2606 OID 16702)
-- Name: member member_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_email_key UNIQUE (email);


--
-- TOC entry 4956 (class 2606 OID 16704)
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (member_id);


--
-- TOC entry 4960 (class 2606 OID 16706)
-- Name: member_role member_role_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_pkey PRIMARY KEY (member_id, role);


--
-- TOC entry 4958 (class 2606 OID 16708)
-- Name: member member_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_username_key UNIQUE (username);


--
-- TOC entry 4962 (class 2606 OID 16710)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (product_id);


--
-- TOC entry 4972 (class 2606 OID 16783)
-- Name: response response_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT response_pkey PRIMARY KEY (response_id);


--
-- TOC entry 4966 (class 2606 OID 16712)
-- Name: sale_order_item sale_order_item_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_pkey PRIMARY KEY (order_item_id);


--
-- TOC entry 4964 (class 2606 OID 16714)
-- Name: sale_order sale_order_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_pkey PRIMARY KEY (order_id);


--
-- TOC entry 4970 (class 2606 OID 16795)
-- Name: feedback uq_feedback_member_order_item; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT uq_feedback_member_order_item UNIQUE (member_id, order_item_id);


--
-- TOC entry 4978 (class 1259 OID 28000)
-- Name: cart_item_cart_id_product_id_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX cart_item_cart_id_product_id_key ON public.cart_item USING btree (cart_id, product_id);


--
-- TOC entry 4975 (class 1259 OID 26947)
-- Name: cart_member_id_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX cart_member_id_key ON public.cart USING btree (member_id);


--
-- TOC entry 4997 (class 2606 OID 28369)
-- Name: cart_item cart_item_cart_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.cart(cart_id) ON DELETE CASCADE;


--
-- TOC entry 4998 (class 2606 OID 28374)
-- Name: cart_item cart_item_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id);


--
-- TOC entry 4996 (class 2606 OID 27624)
-- Name: cart cart_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id) ON DELETE CASCADE;


--
-- TOC entry 5000 (class 2606 OID 28804)
-- Name: discount_product discount_product_discount_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_product
    ADD CONSTRAINT discount_product_discount_id_fkey FOREIGN KEY (discount_id) REFERENCES public.discount(discount_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 5001 (class 2606 OID 28809)
-- Name: discount_product discount_product_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_product
    ADD CONSTRAINT discount_product_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4999 (class 2606 OID 28799)
-- Name: discount_rule discount_rule_discount_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule
    ADD CONSTRAINT discount_rule_discount_id_fkey FOREIGN KEY (discount_id) REFERENCES public.discount(discount_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4991 (class 2606 OID 16754)
-- Name: feedback fk_feedback_member; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT fk_feedback_member FOREIGN KEY (member_id) REFERENCES public.member(member_id) ON DELETE CASCADE;


--
-- TOC entry 4992 (class 2606 OID 16764)
-- Name: feedback fk_feedback_order_item; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT fk_feedback_order_item FOREIGN KEY (order_item_id) REFERENCES public.sale_order_item(order_item_id) ON DELETE CASCADE;


--
-- TOC entry 4993 (class 2606 OID 16759)
-- Name: feedback fk_feedback_product; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT fk_feedback_product FOREIGN KEY (product_id) REFERENCES public.product(product_id) ON DELETE CASCADE;


--
-- TOC entry 4994 (class 2606 OID 16784)
-- Name: response fk_response_feedback; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT fk_response_feedback FOREIGN KEY (feedback_id) REFERENCES public.feedback(feedback_id) ON DELETE CASCADE;


--
-- TOC entry 4995 (class 2606 OID 16789)
-- Name: response fk_response_member; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT fk_response_member FOREIGN KEY (member_id) REFERENCES public.member(member_id) ON DELETE CASCADE;


--
-- TOC entry 4987 (class 2606 OID 16715)
-- Name: member_role member_role_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- TOC entry 4989 (class 2606 OID 16720)
-- Name: sale_order_item sale_order_item_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.sale_order(order_id);


--
-- TOC entry 4990 (class 2606 OID 16725)
-- Name: sale_order_item sale_order_item_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id);


--
-- TOC entry 4988 (class 2606 OID 16730)
-- Name: sale_order sale_order_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


-- Completed on 2026-08-15 18:17:07

--
-- PostgreSQL database dump complete
--

\unrestrict BwCZWinMhwMXffuU4u6YF9v5Ng7TJRZmR0COlUxxTuIWbqlrn0txMUxX9dYMrKA

