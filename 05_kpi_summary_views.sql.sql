use ecommerce_sla_db;

-- clean / non-anomaly orders alter
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN is_anomaly = 0 THEN 1 ELSE 0 END) AS clean_orders,
    SUM(CASE WHEN is_anomaly = 1 THEN 1 ELSE 0 END) AS anomaly_orders,
    SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) AS met_sla_orders,
    SUM(CASE WHEN sla_status = 'Breached SLA' THEN 1 ELSE 0 END) AS breached_sla_orders,
    ROUND(
        100.0 * SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) /
        NULLIF(SUM(CASE WHEN sla_status IN ('Met SLA', 'Breached SLA') THEN 1 ELSE 0 END), 0),
        2
	) AS sla_compliance_pct,
    ROUND(AVG(CASE WHEN is_anomaly = 0 THEN total_fulfillment_days END), 2) AS avg_fulfillment_days,
    ROUND(SUM(CASE WHEN is_anomaly = 0 THEN total_order_value END), 2)AS clean_revenue
FROM order_fulfillment_sla;

-- warehouse-wise sla & fulfillment 
SELECT
    warehouse_id,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) AS met_sla,
    SUM(CASE WHEN sla_status = 'Breached SLA' THEN 1 ELSE 0 END) AS breached_sla,
    ROUND(
        100.0 * SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) /
        NULLIF(SUM(CASE WHEN sla_status IN ('Met SLA ', 'Breached SLA') THEN 1 ELSE 0 END), 0),
        2
	) AS sla_compliance_pct,
    ROUND(AVG(CASE WHEN is_anomaly = 0 THEN dispatch_days END), 2) AS avg_dispatch_days,
    ROUND(AVG(CASE WHEN is_anomaly = 0 THEN total_fulfillment_days END), 2) AS avg_fulfillment_days,
    SUM(is_anomaly) AS anomaly_count
FROM order_fulfillment_sla
GROUP BY warehouse_id
ORDER BY sla_compliance_pct DESC;

SELECT
    shipping_mode,
    MAX(sla_target_days) AS sla_target_days,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) AS met_sla,
    SUM(CASE WHEN sla_status = 'Breached SLA' THEN 1 ELSE 0 END) AS breached_sla,
    ROUND(
        100.0 * SUM(CASE WHEN sla_status = 'Met SLA' THEN 1 ELSE 0 END) /
        NULLIF(SUM(CASE WHEN sla_status IN ('Met SLA', 'Breached SLA') THEN 1 ELSE 0 END), 0),
        2
    ) AS sla_compliance_pct,
    ROUND(AVG(CASE WHEN is_anomaly = 0 THEN total_fulfillment_days END), 2) AS avg_actual_days
FROM order_fulfillment_sla
GROUP BY shipping_mode
ORDER BY sla_target_days ASC;

SELECT
    region,
    category,
    COUNT(*) AS orders_cnt,
    ROUND(SUM(COALESCE(total_order_value, 0)), 2) AS total_value,
    SUM(CASE WHEN sla_status = 'Breached SLA' THEN 1 ELSE 0 END) AS breached_cnt
FROM order_fulfillment_sla
GROUP BY region, category
ORDER BY total_value DESC;

