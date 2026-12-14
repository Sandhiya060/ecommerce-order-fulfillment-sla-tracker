USE ecommerce_sla_db;

DROP TABLE IF EXISTS cleaned_orders;

CREATE TABLE cleaned_orders AS
SELECT
    UPPER(TRIM(order_id)) AS order_id,

    -- 1. Order date standardization
    CASE
        WHEN TRIM(order_date) REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
            THEN STR_TO_DATE(TRIM(order_date), '%Y-%m-%d')
        WHEN TRIM(order_date) REGEXP '^(0[1-9]|[12][0-9]|3[01])/(0[1-9]|1[0-2])/[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(order_date), '%d/%m/%Y')
        WHEN TRIM(order_date) REGEXP '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])-[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(order_date), '%m-%d-%Y')
        ELSE NULL
    END AS order_date,

    -- 2. Ship date standardization
    CASE
        WHEN TRIM(ship_date) REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
            THEN STR_TO_DATE(TRIM(ship_date), '%Y-%m-%d')
        WHEN TRIM(ship_date) REGEXP '^(0[1-9]|[12][0-9]|3[01])/(0[1-9]|1[0-2])/[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(ship_date), '%d/%m/%Y')
        WHEN TRIM(ship_date) REGEXP '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])-[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(ship_date), '%m-%d-%Y')
        ELSE NULL
    END AS ship_date,

    -- 3. Delivery date standardization
    CASE
        WHEN TRIM(delivery_date) REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
            THEN STR_TO_DATE(TRIM(delivery_date), '%Y-%m-%d')
        WHEN TRIM(delivery_date) REGEXP '^(0[1-9]|[12][0-9]|3[01])/(0[1-9]|1[0-2])/[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(delivery_date), '%d/%m/%Y')
        WHEN TRIM(delivery_date) REGEXP '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])-[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(delivery_date), '%m-%d-%Y')
        ELSE NULL
    END AS delivery_date,

    UPPER(TRIM(customer_id)) AS customer_id,

    -- 4. Region standardization
    CASE
        WHEN TRIM(region) = '' OR region IS NULL THEN 'Unknown'
        ELSE CONCAT(UPPER(LEFT(TRIM(region), 1)), LOWER(SUBSTRING(TRIM(region), 2)))
    END AS region,

    -- 5. Warehouse standardization
    CASE
        WHEN TRIM(warehouse_id) = '' OR warehouse_id IS NULL THEN 'Unassigned'
        ELSE CONCAT(
            'WH-',
            UPPER(LEFT(SUBSTRING_INDEX(REPLACE(TRIM(warehouse_id), '_', '-'), '-', -1), 1)),
            LOWER(SUBSTRING(SUBSTRING_INDEX(REPLACE(TRIM(warehouse_id), '_', '-'), '-', -1), 2))
        )
    END AS warehouse_id,

    -- 6. Category typo fixes
    CASE
        WHEN LOWER(TRIM(category)) IN ('electronics', 'electrnics') THEN 'Electronics'
        WHEN LOWER(TRIM(category)) IN ('apparel', 'apparl') THEN 'Apparel'
        WHEN LOWER(TRIM(category)) IN ('home & kitchen', 'home & kichen', 'home and kitchen') THEN 'Home & Kitchen'
        WHEN LOWER(TRIM(category)) = 'beauty' THEN 'Beauty'
        WHEN LOWER(TRIM(category)) = 'sports' THEN 'Sports'
        WHEN LOWER(TRIM(category)) = 'books' THEN 'Books'
        ELSE 'Other'
    END AS category,

    -- 7. Shipping mode standardization
    CASE
        WHEN LOWER(TRIM(shipping_mode)) IN ('standard', 'std') THEN 'Standard'
        WHEN LOWER(TRIM(shipping_mode)) = 'express' THEN 'Express'
        WHEN LOWER(TRIM(shipping_mode)) IN ('same-day', 'same day', 'sameday') THEN 'Same-Day'
        ELSE 'Standard'
    END AS shipping_mode,

    -- 8. SLA Target Days
    CASE
        WHEN LOWER(TRIM(shipping_mode)) IN ('same-day', 'same day', 'sameday') THEN 1
        WHEN LOWER(TRIM(shipping_mode)) = 'express' THEN 2
        ELSE 5
    END AS sla_target_days,

    -- 9. Order status standardization
    CASE
        WHEN LOWER(TRIM(order_status)) = 'delivered' THEN 'Delivered'
        WHEN LOWER(TRIM(order_status)) = 'shipped' THEN 'Shipped'
        WHEN LOWER(TRIM(order_status)) = 'pending' THEN 'Pending'
        WHEN LOWER(TRIM(order_status)) IN ('cancelled', 'canceled') THEN 'Cancelled'
        WHEN LOWER(TRIM(order_status)) IN ('returned', 'return') THEN 'Returned'
        ELSE 'Unknown'
    END AS order_status,

    -- 10. Payment method standardization
    CASE
        WHEN TRIM(payment_method) = '' OR payment_method IS NULL THEN 'Unknown'
        WHEN LOWER(TRIM(payment_method)) = 'upi' THEN 'UPI'
        WHEN LOWER(TRIM(payment_method)) = 'cod' THEN 'COD'
        WHEN LOWER(TRIM(payment_method)) = 'credit card' THEN 'Credit Card'
        WHEN LOWER(TRIM(payment_method)) = 'debit card' THEN 'Debit Card'
        WHEN LOWER(TRIM(payment_method)) = 'netbanking' THEN 'NetBanking'
        ELSE TRIM(payment_method)
    END AS payment_method,

    -- 11. Quantity cleaning
    CASE
        WHEN TRIM(quantity) REGEXP '^-?[0-9]+(\\.[0-9]+)?$'
            THEN ROUND(0 + TRIM(quantity), 0)
        ELSE NULL
    END AS quantity,

    -- 12. Order amount cleaning
    CASE
        WHEN REPLACE(REPLACE(REPLACE(TRIM(order_amount), '₹', ''), '$', ''), ',', '') REGEXP '^-?[0-9]+(\\.[0-9]+)?$'
            THEN 0 + REPLACE(REPLACE(REPLACE(TRIM(order_amount), '₹', ''), '$', ''), ',', '')
        ELSE NULL
    END AS order_amount,

    -- 13. Shipping cost cleaning
    CASE
        WHEN REPLACE(REPLACE(REPLACE(TRIM(shipping_cost), '₹', ''), '$', ''), ',', '') REGEXP '^-?[0-9]+(\\.[0-9]+)?$'
            THEN 0 + REPLACE(REPLACE(REPLACE(TRIM(shipping_cost), '₹', ''), '$', ''), ',', '')
        ELSE NULL
    END AS shipping_cost

FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(order_id)
            ORDER BY
                (CASE WHEN TRIM(delivery_date) <> '' THEN 1 ELSE 0 END) DESC,
                (CASE WHEN TRIM(ship_date) <> '' THEN 1 ELSE 0 END) DESC
        ) AS rn
    FROM raw_orders
    WHERE TRIM(order_id) <> ''
) AS ranked_orders
WHERE rn = 1;

SELECT COUNT(*) AS total_cleaned_rows FROM cleaned_orders;
SELECT * FROM cleaned_orders LIMIT 10;