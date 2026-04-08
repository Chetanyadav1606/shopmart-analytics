-- ============================================================
-- SALES ANALYTICS — Window Functions, Trends, Rankings
-- ============================================================

-- ──────────────────────────────────────────────────────────
-- Q1: Monthly Revenue Trend with Month-over-Month Growth
--     Concepts: CTE, DATE_TRUNC, LAG(), window function
-- ──────────────────────────────────────────────────────────
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', o.created_at)        AS month,
        COUNT(DISTINCT o.id)                      AS total_orders,
        COUNT(DISTINCT o.customer_id)             AS unique_customers,
        ROUND(SUM(o.total_amount)::NUMERIC, 2)    AS revenue,
        ROUND(AVG(o.total_amount)::NUMERIC, 2)    AS avg_order_value
    FROM orders o
    WHERE o.status NOT IN ('cancelled', 'refunded')
    GROUP BY DATE_TRUNC('month', o.created_at)
),
with_growth AS (
    SELECT
        TO_CHAR(month, 'Mon YYYY')               AS period,
        total_orders,
        unique_customers,
        revenue,
        avg_order_value,
        LAG(revenue)  OVER (ORDER BY month)       AS prev_month_revenue,
        ROUND(
            100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
                  / NULLIF(LAG(revenue) OVER (ORDER BY month), 0)
        , 2)                                      AS mom_growth_pct,
        SUM(revenue)  OVER (ORDER BY month
                            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                                  AS running_total
    FROM monthly_revenue
)
SELECT * FROM with_growth ORDER BY period;


-- ──────────────────────────────────────────────────────────
-- Q2: Top 10 Products by Revenue — RANK() per Category
--     Concepts: JOIN, RANK(), PARTITION BY, HAVING
-- ──────────────────────────────────────────────────────────
WITH product_revenue AS (
    SELECT
        p.id,
        p.name                                       AS product_name,
        p.brand,
        c.name                                       AS category,
        COUNT(oi.id)                                 AS times_ordered,
        SUM(oi.quantity)                             AS units_sold,
        ROUND(SUM(oi.total_price)::NUMERIC, 2)       AS total_revenue,
        ROUND(AVG(oi.unit_price)::NUMERIC, 2)        AS avg_selling_price,
        ROUND(AVG(p.price - p.cost_price)::NUMERIC, 2) AS avg_margin
    FROM order_items  oi
    JOIN products     p  ON p.id  = oi.product_id
    JOIN categories   c  ON c.id  = p.category_id
    JOIN orders       o  ON o.id  = oi.order_id
    WHERE o.status NOT IN ('cancelled','refunded')
    GROUP BY p.id, p.name, p.brand, c.name
    HAVING SUM(oi.total_price) > 0
),
ranked AS (
    SELECT
        *,
        RANK()       OVER (ORDER BY total_revenue DESC)                   AS overall_rank,
        RANK()       OVER (PARTITION BY category ORDER BY total_revenue DESC) AS category_rank,
        ROUND(100.0 * total_revenue / SUM(total_revenue) OVER (), 2)     AS revenue_share_pct,
        NTILE(4)     OVER (ORDER BY total_revenue DESC)                   AS revenue_quartile
    FROM product_revenue
)
SELECT *
FROM   ranked
ORDER  BY overall_rank
LIMIT  20;


-- ──────────────────────────────────────────────────────────
-- Q3: Day-of-Week & Hour-of-Day Sales Pattern
--     Concepts: EXTRACT, GROUP BY, aggregation
-- ──────────────────────────────────────────────────────────
SELECT
    TO_CHAR(created_at, 'Day')          AS day_name,
    EXTRACT(DOW FROM created_at)         AS day_num,
    EXTRACT(HOUR FROM created_at)        AS hour_of_day,
    COUNT(*)                             AS total_orders,
    ROUND(SUM(total_amount)::NUMERIC, 2) AS revenue,
    ROUND(AVG(total_amount)::NUMERIC, 2) AS avg_order_value
FROM   orders
WHERE  status NOT IN ('cancelled','refunded')
GROUP  BY day_name, day_num, hour_of_day
ORDER  BY day_num, hour_of_day;


-- ──────────────────────────────────────────────────────────
-- Q4: City-wise Sales Leaderboard
--     Concepts: GROUP BY, JOIN, subquery, RANK()
-- ──────────────────────────────────────────────────────────
SELECT
    o.shipping_city                              AS city,
    COUNT(DISTINCT o.id)                         AS total_orders,
    COUNT(DISTINCT o.customer_id)                AS customers,
    ROUND(SUM(o.total_amount)::NUMERIC, 2)       AS total_revenue,
    ROUND(AVG(o.total_amount)::NUMERIC, 2)       AS avg_order_value,
    RANK() OVER (ORDER BY SUM(o.total_amount) DESC) AS revenue_rank
FROM orders o
WHERE o.status NOT IN ('cancelled','refunded')
  AND o.shipping_city IS NOT NULL
GROUP BY o.shipping_city
ORDER BY total_revenue DESC;


-- ──────────────────────────────────────────────────────────
-- Q5: Revenue Contribution of Top-20% Products (Pareto)
--     Concepts: CTE, window function, cumulative %, CASE
-- ──────────────────────────────────────────────────────────
WITH product_rev AS (
    SELECT
        p.name,
        ROUND(SUM(oi.total_price)::NUMERIC, 2) AS revenue
    FROM order_items oi
    JOIN products p    ON p.id = oi.product_id
    JOIN orders   o    ON o.id = oi.order_id
    WHERE o.status NOT IN ('cancelled','refunded')
    GROUP BY p.name
),
cumulative AS (
    SELECT
        name,
        revenue,
        ROUND(100.0 * revenue / SUM(revenue) OVER (), 2) AS pct,
        ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
              / SUM(revenue) OVER (), 2)                  AS cumulative_pct,
        ROW_NUMBER() OVER (ORDER BY revenue DESC)         AS rn,
        COUNT(*)     OVER ()                              AS total_products
    FROM product_rev
)
SELECT
    name,
    revenue,
    pct            AS pct_of_total,
    cumulative_pct,
    CASE WHEN cumulative_pct <= 80 THEN 'Top 80% Revenue (Vital Few)'
         ELSE 'Bottom 20% Revenue (Trivial Many)'
    END            AS pareto_bucket
FROM cumulative
ORDER BY rn;


-- ──────────────────────────────────────────────────────────
-- Q6: Payment Method Breakdown with Trend
--     Concepts: FILTER, CASE WHEN, GROUP BY
-- ──────────────────────────────────────────────────────────
SELECT
    payment_method,
    COUNT(*)                                           AS total_transactions,
    ROUND(SUM(amount)::NUMERIC, 2)                     AS total_amount,
    ROUND(AVG(amount)::NUMERIC, 2)                     AS avg_amount,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_share,
    COUNT(*) FILTER (WHERE status = 'completed')        AS completed,
    COUNT(*) FILTER (WHERE status = 'failed')           AS failed,
    COUNT(*) FILTER (WHERE status = 'refunded')         AS refunded
FROM payments
GROUP BY payment_method
ORDER BY total_amount DESC;
