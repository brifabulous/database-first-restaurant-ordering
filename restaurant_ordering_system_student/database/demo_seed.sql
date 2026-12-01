-- Run once after restoring BrianOskar_Db.sql into a fresh demo database.
BEGIN;

INSERT INTO product (name, description, price, category, is_available)
VALUES
    ('Margherita Pizza', 'Tomato, mozzarella, and fresh basil.', 18.90, 'Pizza', true),
    ('Chicken Burger', 'Grilled chicken, lettuce, and pickles.', 15.50, 'Burgers', true),
    ('Caesar Salad', 'Romaine, croutons, and Parmesan.', 12.90, 'Salads', true),
    ('Iced Lemon Tea', 'Black tea over ice with fresh lemon.', 3.80, 'Drinks', true),
    ('Chocolate Brownie', 'Warm brownie with vanilla ice cream.', 6.90, 'Desserts', true);

WITH promotion AS (
    INSERT INTO discount (name, discount_type, is_stackable, is_active)
    VALUES ('Pizza Tiered Discount', 'PRODUCT_QUANTITY', true, true)
    RETURNING discount_id
)
INSERT INTO discount_product (discount_id, product_id)
SELECT promotion.discount_id, product.product_id
FROM promotion CROSS JOIN product
WHERE product.name = 'Margherita Pizza';

WITH promotion AS (
    INSERT INTO discount (name, discount_type, is_stackable, is_active)
    VALUES ('Chicken Burger Quantity Discount', 'PRODUCT_QUANTITY', true, true)
    RETURNING discount_id
)
INSERT INTO discount_product (discount_id, product_id)
SELECT promotion.discount_id, product.product_id
FROM promotion CROSS JOIN product
WHERE product.name = 'Chicken Burger';

INSERT INTO discount_rule (discount_id, minimum_quantity, discount_percentage)
SELECT discount.discount_id, tier.minimum_quantity, tier.discount_percentage
FROM (VALUES
    ('Pizza Tiered Discount', 5, 15.00),
    ('Pizza Tiered Discount', 7, 20.00),
    ('Chicken Burger Quantity Discount', 3, 10.00)
) AS tier(name, minimum_quantity, discount_percentage)
JOIN discount USING (name);

WITH promotion AS (
    INSERT INTO discount (name, discount_type, is_stackable, is_active)
    VALUES ('Spend $100 Discount', 'CART_VALUE', true, true)
    RETURNING discount_id
)
INSERT INTO discount_rule (discount_id, minimum_cart_value, discount_percentage)
SELECT discount_id, 100.00, 5.00 FROM promotion;

WITH promotion AS (
    INSERT INTO discount (name, discount_type, is_stackable, is_active)
    VALUES ('Tiered Delivery Discount', 'DELIVERY', true, true)
    RETURNING discount_id
)
INSERT INTO discount_rule (discount_id, minimum_cart_value, delivery_fee)
SELECT discount_id, tier.minimum_cart_value, tier.delivery_fee
FROM promotion CROSS JOIN (VALUES
    (0.00, 8.00),
    (50.00, 5.00),
    (100.00, 0.00)
) AS tier(minimum_cart_value, delivery_fee);

COMMIT;
