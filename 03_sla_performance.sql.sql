USE ecommerce_sla_db;

-- 1. Individual Anomaly Counts Summary
SELECT
    SUM(CASE WHEN ship_date IS NOT NULL AND order_date IS NOT NULL AND ship_date < order_date THEN 1 ELSE 0 END) AS ship_before_order_cnt,
    SUM(CASE WHEN delivery_date IS NOT NULL AND ship_date IS NOT NULL AND delivery_date < ship_date THEN 1 ELSE 0 END) AS delivery_before_ship_cnt,
    SUM(CASE WHEN delivery_date IS NOT NULL AND order_date IS NOT NULL AND delivery_date < order_date THEN 1 ELSE 0 END) AS delivery_before_order_cnt,
    SUM(CASE WHEN order_status IN ('Cancelled', 'Pending') AND delivery_date IS NOT NULL THEN 1 ELSE 0 END) AS cancel_or_pending_with_delivery_cnt,
    SUM(CASE WHEN quantity IS NULL OR quantity <= 0 THEN 1 ELSE 0 END) AS invalid_quantity_cnt,
    SUM(CASE WHEN order_amount IS NULL OR order_amount <= 0 THEN 1 ELSE 0 END) AS invalid_order_amount_cnt,
    SUM(CASE WHEN shipping_cost IS NULL OR shipping_cost < 0 THEN 1 ELSE 0 END) AS invalid_shipping_cost_cnt
FROM cleaned_orders;

-- 2. Row-Level Anomaly Audit View / Query
SELECT
    order_id,
    order_date,
    ship_date,
    delivery_date,
    warehouse_id,
    shipping_mode,
    order_status,
    quantity,
    order_amount,
    shipping_cost,
    CONCAT_WS(' | ',
        CASE WHEN ship_date IS NOT NULL AND order_date IS NOT NULL AND ship_date < order_date
            THEN 'Ship Before Order' END,
        CASE WHEN delivery_date IS NOT NULL AND ship_date IS NOT NULL AND delivery_date < ship_date
            THEN 'Delivery Before Ship' END,
        CASE WHEN delivery_date IS NOT NULL AND order_date IS NOT NULL AND delivery_date < order_date
            THEN 'Delivery Before Order' END,
        CASE WHEN order_status IN ('Cancelled', 'Pending') AND delivery_date IS NOT NULL
            THEN 'Invalid Status-Delivery' END,
        CASE WHEN quantity IS NULL OR quantity <= 0
            THEN 'Invalid Quantity' END,
        CASE WHEN order_amount IS NULL OR order_amount <= 0
            THEN 'Invalid Order Amount' END,
        CASE WHEN shipping_cost IS NULL OR shipping_cost < 0
            THEN 'Invalid Shipping Cost' END
    ) AS anomaly_flags
FROM cleaned_orders
WHERE
    (ship_date IS NOT NULL AND order_date IS NOT NULL AND ship_date < order_date)
    OR (delivery_date IS NOT NULL AND ship_date IS NOT NULL AND delivery_date < ship_date)
    OR (delivery_date IS NOT NULL AND order_date IS NOT NULL AND delivery_date < order_date)
    OR (order_status IN ('Cancelled', 'Pending') AND delivery_date IS NOT NULL)
    OR (quantity IS NULL OR quantity <= 0)
    OR (order_amount IS NULL OR order_amount <= 0)
    OR (shipping_cost IS NULL OR shipping_cost < 0)
ORDER BY order_id;