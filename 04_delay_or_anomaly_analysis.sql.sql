USE ecommerce_sla_db;

DROP TABLE IF EXISTS order_fulfillment_sla;

CREATE TABLE order_fulfillment_sla AS
SELECT
    c.*,

    -- Dispatch & Delivery Lead Times
    CASE
        WHEN c.ship_date IS NOT NULL AND c.order_date IS NOT NULL
            THEN DATEDIFF(c.ship_date, c.order_date)
        ELSE NULL
    END AS dispatch_days,

    CASE
        WHEN c.delivery_date IS NOT NULL AND c.ship_date IS NOT NULL
            THEN DATEDIFF(c.delivery_date, c.ship_date)
        ELSE NULL
    END AS transit_days,

    CASE
        WHEN c.delivery_date IS NOT NULL AND c.order_date IS NOT NULL
            THEN DATEDIFF(c.delivery_date, c.order_date)
        ELSE NULL
    END AS total_fulfillment_days,

    -- Total Order Value
    ROUND(COALESCE(c.order_amount, 0) + COALESCE(c.shipping_cost, 0), 2) AS total_order_value,

    -- Anomaly Flag (1 = Anomaly irukku, 0 = Clean)
    CASE
        WHEN (c.ship_date IS NOT NULL AND c.order_date IS NOT NULL AND c.ship_date < c.order_date)
          OR (c.delivery_date IS NOT NULL AND c.ship_date IS NOT NULL AND c.delivery_date < c.ship_date)
          OR (c.delivery_date IS NOT NULL AND c.order_date IS NOT NULL AND c.delivery_date < c.order_date)
          OR (c.order_status IN ('Cancelled', 'Pending') AND c.delivery_date IS NOT NULL)
          OR (c.quantity IS NULL OR c.quantity <= 0)
          OR (c.order_amount IS NULL OR c.order_amount <= 0)
          OR (c.shipping_cost IS NULL OR c.shipping_cost < 0)
        THEN 1
        ELSE 0
    END AS is_anomaly,

    -- SLA Status
    CASE
        WHEN c.order_status IN ('Cancelled', 'Returned')
            THEN c.order_status
        WHEN (c.ship_date IS NOT NULL AND c.order_date IS NOT NULL AND c.ship_date < c.order_date)
          OR (c.delivery_date IS NOT NULL AND c.ship_date IS NOT NULL AND c.delivery_date < c.ship_date)
          OR (c.delivery_date IS NOT NULL AND c.order_date IS NOT NULL AND c.delivery_date < c.order_date)
          OR (c.order_status IN ('Cancelled', 'Pending') AND c.delivery_date IS NOT NULL)
            THEN 'Date/Status Anomaly'
        WHEN c.delivery_date IS NULL
            THEN 'Pending / In-Transit'
        WHEN DATEDIFF(c.delivery_date, c.order_date) <= c.sla_target_days
            THEN 'Met SLA'
        ELSE 'Breached SLA'
    END AS sla_status

FROM cleaned_orders c;

-- Verify SLA table
SELECT sla_status, COUNT(*) AS order_cnt
FROM order_fulfillment_sla
GROUP BY sla_status
ORDER BY order_cnt DESC;
           