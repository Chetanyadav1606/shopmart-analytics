-- ============================================================
-- CUSTOMER SEGMENTATION — RFM Analysis + Cohorts
-- Concepts: CTEs, Window Functions, CASE, NTILE, Subqueries
-- ============================================================

-- ──────────────────────────────────────────────────────────
-- Q1: Full RFM Segmentation (Recency · Frequency · Monetary)
--     The gold standard of customer analytics
-- ──────────────────────────────────────────────────────────
WITH rfm_raw AS (
    SELECT
        c.id                                                   AS customer_id,
        c.first_name || ' ' || c.last_name                     AS customer_name,
        c.email,
        c.city,
        c.segment                                              AS db_segment,
        EXTRACT(DAY FROM NOW() - MAX(o.created_at))::INT       AS recency_days,
        COUNT(DISTINCT o.id)                                   AS frequency,
        ROUND(SUM(o.total_amount)::NUMERIC, 2)                 AS monetary
    FROM customers  c
    JOIN orders     o ON o.customer_id = c.id
    WHERE o.status NOT IN ('cancelled','refunded')
    GROUP BY c.id, c.first_name, c.last_name, c.email, c.city, c.segment
),
rfm_scores AS (
    SELECT
        *,
        -- Lower recency_days = more recent → higher score
        NTILE(5) OVER (ORDER BY recency_days DESC)  AS r_score,
        NTILE(5) OVER (ORDER BY frequency    ASC)   AS f_score,
        NTILE(5) OVER (ORDER BY monetary     ASC)   AS m_score
    FROM rfm_raw
),
rfm_segments AS (
    SELECT
        *,
        (r_score + f_score + m_score)               AS rfm_total,
        CONCAT(r_score, f_score, m_score)           AS rfm_code,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 4 AND f_score <= 2               THEN 'New Customers'
            WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 3 THEN 'Potential Loyalists'
            WHEN r_score <= 2 AND f_score >= 4               THEN 'At Risk'
            WHEN r_score = 1 AND f_score >= 4               THEN 'Lost Champions'
            WHEN r_score <= 2 AND f_score <= 2               THEN 'Hibernating'
            ELSE 'Needs Attention'
        END                                         AS rfm_segment
    FROM rfm_scores
)
SELECT
    rfm_segment,
    COUNT(*)                                   AS customer_count,
    ROUND(AVG(recency_days)::NUMERIC, 1)       AS avg_recency_days,
    ROUND(AVG(frequency)::NUMERIC, 2)          AS avg_orders,
    ROUND(AVG(monetary)::NUMERIC, 2)           AS avg_lifetime_value,
    ROUND(SUM(monetary)::NUMERIC, 2)           AS total_segment_revenue,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM rfm_segments
GROUP BY rfm_segment
ORDER BY avg_lifetime_value DESC;


-- ──────────────────────────────────────────────────────────
-- Q2: Top 20 High-Value Customers (Detail)
--     Concepts: nested CTE, ROW_NUMBER, RANK
-- ──────────────────────────────────────────────────────────
WITH customer_stats AS (
    SELECT
        c.id,
        c.first_name || ' ' || c.last_name                AS name,
        c.email,
        c.city,
        c.segment,
        COUNT(DISTINCT o.id)                               AS total_orders,
        ROUND(SUM(o.total_amount)::NUMERIC, 2)             AS lifetime_value,
        ROUND(AVG(o.total_amount)::NUMERIC, 2)             AS avg_order_value,
        MIN(o.created_at)::DATE                            AS first_order_date,
        MAX(o.created_at)::DATE                            AS last_order_date,
        EXTRACT(DAY FROM NOW() - MAX(o.created_at))::INT   AS days_since_last_order
    FROM customers c
    JOIN orders    o ON o.customer_id = c.id
    WHERE o.status NOT IN ('cancelled','refunded')
    GROUP BY c.id, c.first_name, c.last_name, c.email, c.city, c.segment
)
SELECT
    ROW_NUMBER() OVER (ORDER BY lifetime_value DESC) AS rank,
    name,
    email,
    city,
    segment,
    total_orders,
    lifetime_value,
    avg_order_value,
    days_since_last_order,
    first_order_date,
    last_order_date
FROM customer_stats
ORDER BY lifetime_value DESC
LIMIT 20;


-- ──────────────────────────────────────────────────────────
-- Q3: Customer Cohort Retention Analysis
--     Concepts: SELF JOIN, DATE_TRUNC, CTE, COUNT DISTINCT
-- ──────────────────────────────────────────────────────────
WITH first_orders AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(created_at)) AS cohort_month
    FROM orders
    WHERE status NOT IN ('cancelled','refunded')
    GROUP BY customer_id
),
order_activity AS (
    SELECT
        o.customer_id,
        DATE_TRUNC('month', o.created_at)   AS order_month,
        f.cohort_month
    FROM orders      o
    JOIN first_orders f ON f.customer_id = o.customer_id
    WHERE o.status NOT IN ('cancelled','refunded')
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_customers
    FROM first_orders
    GROUP BY cohort_month
),
retention AS (
    SELECT
        oa.cohort_month,
        EXTRACT(MONTH FROM AGE(oa.order_month, oa.cohort_month))::INT AS month_number,
        COUNT(DISTINCT oa.customer_id)                                  AS active_customers
    FROM order_activity oa
    GROUP BY oa.cohort_month, month_number
)
SELECT
    TO_CHAR(r.cohort_month, 'Mon YYYY')   AS cohort,
    cs.cohort_customers,
    r.month_number,
    r.active_customers,
    ROUND(100.0 * r.active_customers / cs.cohort_customers, 1) AS retention_pct
FROM retention    r
JOIN cohort_size  cs ON cs.cohort_month = r.cohort_month
WHERE r.month_number BETWEEN 0 AND 6
ORDER BY r.cohort_month, r.month_number;


-- ──────────────────────────────────────────────────────────
-- Q4: Churn Risk — Customers with No Activity in 90 Days
--     Concepts: Correlated Subquery, NOT EXISTS, DATEDIFF
-- ──────────────────────────────────────────────────────────
SELECT
    c.id,
    c.first_name || ' ' || c.last_name                AS name,
    c.email,
    c.segment,
    MAX(o.created_at)::DATE                           AS last_order_date,
    EXTRACT(DAY FROM NOW() - MAX(o.created_at))::INT  AS inactive_days,
    COUNT(o.id)                                       AS total_orders,
    ROUND(SUM(o.total_amount)::NUMERIC, 2)            AS lifetime_value,
    CASE
        WHEN EXTRACT(DAY FROM NOW() - MAX(o.created_at)) > 365 THEN 'Lost'
        WHEN EXTRACT(DAY FROM NOW() - MAX(o.created_at)) > 180 THEN 'High Risk'
        WHEN EXTRACT(DAY FROM NOW() - MAX(o.created_at)) > 90  THEN 'At Risk'
        ELSE 'Active'
    END                                               AS churn_risk
FROM customers c
JOIN orders    o ON o.customer_id = c.id
WHERE o.status NOT IN ('cancelled','refunded')
GROUP BY c.id, c.first_name, c.last_name, c.email, c.segment
HAVING EXTRACT(DAY FROM NOW() - MAX(o.created_at)) > 90
ORDER BY inactive_days DESC;


-- ──────────────────────────────────────────────────────────
-- Q5: Customers Who Spend Above Average — Subquery
--     Concepts: Scalar subquery in WHERE, EXISTS
-- ──────────────────────────────────────────────────────────
SELECT
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email,
    c.city,
    COUNT(o.id)                        AS orders,
    ROUND(SUM(o.total_amount)::NUMERIC, 2) AS total_spent
FROM customers c
JOIN orders    o ON o.customer_id = c.id
WHERE o.status NOT IN ('cancelled','refunded')
  AND (
        -- Correlated subquery: customer avg > global avg
        SELECT AVG(o2.total_amount)
        FROM   orders o2
        WHERE  o2.customer_id = c.id
          AND  o2.status NOT IN ('cancelled','refunded')
      ) > (
        SELECT AVG(total_amount) FROM orders WHERE status NOT IN ('cancelled','refunded')
      )
GROUP BY c.id, c.first_name, c.last_name, c.email, c.city
ORDER BY total_spent DESC;
