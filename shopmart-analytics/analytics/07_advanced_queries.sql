-- ============================================================
-- ADVANCED QUERIES — Showcase of Complex SQL Patterns
-- Joins · Nested Queries · Window Functions · CTEs · HAVING
-- ============================================================

-- ──────────────────────────────────────────────────────────
-- Q1: Full Order Report — 5-Table JOIN
--     Products + Orders + Customers + Categories + Payments
-- ──────────────────────────────────────────────────────────
SELECT
    o.id                                          AS order_id,
    c.first_name || ' ' || c.last_name            AS customer,
    c.email,
    c.segment,
    o.created_at::DATE                            AS order_date,
    o.status                                      AS order_status,
    p.name                                        AS product,
    cat.name                                      AS category,
    p.brand,
    oi.quantity,
    oi.unit_price,
    oi.total_price,
    py.payment_method,
    py.status                                     AS payment_status,
    o.total_amount
FROM orders      o
JOIN customers   c   ON  c.id  = o.customer_id
JOIN order_items oi  ON  oi.order_id = o.id
JOIN products    p   ON  p.id  = oi.product_id
JOIN categories  cat ON  cat.id = p.category_id
LEFT JOIN payments py ON  py.order_id = o.id      -- LEFT JOIN: orders may lack payment
ORDER BY o.created_at DESC
LIMIT 50;


-- ──────────────────────────────────────────────────────────
-- Q2: Running Revenue + Order Count — Cumulative Window
--     ROW_NUMBER, SUM OVER, COUNT OVER
-- ──────────────────────────────────────────────────────────
SELECT
    o.id                                                  AS order_id,
    o.created_at::DATE                                    AS order_date,
    c.first_name || ' ' || c.last_name                    AS customer,
    o.total_amount,
    SUM(o.total_amount) OVER (ORDER BY o.created_at
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_revenue,
    COUNT(o.id)         OVER (ORDER BY o.created_at
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_order_count,
    ROW_NUMBER()        OVER (ORDER BY o.created_at)      AS order_sequence,
    ROW_NUMBER()        OVER (PARTITION BY o.customer_id
                              ORDER BY o.created_at)       AS customer_order_number
FROM orders    o
JOIN customers c ON c.id = o.customer_id
WHERE o.status NOT IN ('cancelled','refunded')
ORDER BY o.created_at;


-- ──────────────────────────────────────────────────────────
-- Q3: Brand Performance — GROUPING SETS (multi-level rollup)
--     Grand total + category total + brand total in one query
-- ──────────────────────────────────────────────────────────
SELECT
    COALESCE(cat.name, '── ALL CATEGORIES ──')   AS category,
    COALESCE(p.brand,  '── ALL BRANDS ──')        AS brand,
    COUNT(DISTINCT oi.order_id)                   AS orders,
    SUM(oi.quantity)                              AS units_sold,
    ROUND(SUM(oi.total_price)::NUMERIC, 2)        AS revenue,
    ROUND(AVG(oi.unit_price)::NUMERIC, 2)         AS avg_price
FROM order_items oi
JOIN products    p   ON p.id   = oi.product_id
JOIN categories  cat ON cat.id = p.category_id
JOIN orders      o   ON o.id   = oi.order_id
WHERE o.status NOT IN ('cancelled','refunded')
GROUP BY GROUPING SETS (
    (cat.name, p.brand),   -- brand within category
    (cat.name),            -- category total
    ()                     -- grand total
)
ORDER BY
    GROUPING(cat.name),
    category NULLS LAST,
    revenue DESC NULLS LAST;


-- ──────────────────────────────────────────────────────────
-- Q4: Finding Repeat Buyers — EXISTS + Subquery
--     Customers with 3+ orders in any 90-day window
-- ──────────────────────────────────────────────────────────
SELECT DISTINCT
    c.id,
    c.first_name || ' ' || c.last_name  AS customer,
    c.email,
    c.segment
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o1
    WHERE o1.customer_id = c.id
      AND o1.status NOT IN ('cancelled','refunded')
      AND (
          -- Nested subquery: count orders within 90 days of this order
          SELECT COUNT(*)
          FROM orders o2
          WHERE o2.customer_id = c.id
            AND o2.status NOT IN ('cancelled','refunded')
            AND o2.created_at BETWEEN o1.created_at
                                  AND o1.created_at + INTERVAL '90 days'
      ) >= 3
)
ORDER BY c.id;


-- ──────────────────────────────────────────────────────────
-- Q5: Product Inventory Alert — HAVING + Subquery
--     Products selling fast but stock is critically low
-- ──────────────────────────────────────────────────────────
SELECT
    p.name,
    p.brand,
    p.stock_quantity                               AS current_stock,
    SUM(oi.quantity)                               AS total_sold,
    ROUND(AVG(oi.quantity)::NUMERIC, 1)            AS avg_qty_per_order,
    -- Days of stock remaining at current sell rate
    ROUND(
        p.stock_quantity::NUMERIC /
        NULLIF(SUM(oi.quantity)::NUMERIC / 30, 0)
    , 0)                                           AS days_of_stock_remaining,
    CASE
        WHEN p.stock_quantity = 0           THEN '🔴 OUT OF STOCK'
        WHEN p.stock_quantity < 10          THEN '🟠 CRITICAL (< 10)'
        WHEN p.stock_quantity < 30          THEN '🟡 LOW (< 30)'
        ELSE                                     '🟢 OK'
    END                                            AS stock_status
FROM products    p
JOIN order_items oi ON oi.product_id = p.id
JOIN orders      o  ON o.id = oi.order_id
WHERE o.status NOT IN ('cancelled','refunded')
  AND o.created_at >= NOW() - INTERVAL '30 days'
GROUP BY p.id, p.name, p.brand, p.stock_quantity
HAVING p.stock_quantity < 50
ORDER BY days_of_stock_remaining NULLS LAST, current_stock;


-- ──────────────────────────────────────────────────────────
-- Q6: Customer Purchase Gap Analysis — LAG()
--     How many days between a customer's consecutive orders?
-- ──────────────────────────────────────────────────────────
WITH customer_orders AS (
    SELECT
        customer_id,
        id                                       AS order_id,
        created_at,
        total_amount,
        LAG(created_at) OVER (
            PARTITION BY customer_id
            ORDER BY created_at
        )                                        AS prev_order_at,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY created_at
        )                                        AS order_num
    FROM orders
    WHERE status NOT IN ('cancelled','refunded')
)
SELECT
    co.customer_id,
    c.first_name || ' ' || c.last_name           AS customer,
    co.order_num,
    co.created_at::DATE                          AS order_date,
    co.prev_order_at::DATE                       AS previous_order_date,
    EXTRACT(DAY FROM co.created_at - co.prev_order_at)::INT AS days_between_orders,
    co.total_amount
FROM customer_orders co
JOIN customers c ON c.id = co.customer_id
WHERE co.prev_order_at IS NOT NULL    -- skip first order
ORDER BY days_between_orders;


-- ──────────────────────────────────────────────────────────
-- Q7: Top Category by Revenue Each Month — RANK() + CTE
-- ──────────────────────────────────────────────────────────
WITH monthly_cat_rev AS (
    SELECT
        DATE_TRUNC('month', o.created_at)        AS month,
        cat.name                                  AS category,
        ROUND(SUM(oi.total_price)::NUMERIC, 2)    AS revenue
    FROM order_items oi
    JOIN products    p   ON p.id   = oi.product_id
    JOIN categories  cat ON cat.id = p.category_id
    JOIN orders      o   ON o.id   = oi.order_id
    WHERE o.status NOT IN ('cancelled','refunded')
      AND cat.parent_id IS NULL                   -- top-level categories only
    GROUP BY DATE_TRUNC('month', o.created_at), cat.name
),
ranked AS (
    SELECT
        TO_CHAR(month, 'Mon YYYY') AS period,
        category,
        revenue,
        RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS rnk
    FROM monthly_cat_rev
)
SELECT period, category, revenue
FROM   ranked
WHERE  rnk = 1
ORDER  BY period;


-- ──────────────────────────────────────────────────────────
-- Q8: Revenue by Segment with CASE + HAVING
-- ──────────────────────────────────────────────────────────
SELECT
    c.segment,
    COUNT(DISTINCT c.id)                             AS customers,
    COUNT(DISTINCT o.id)                             AS total_orders,
    ROUND(SUM(o.total_amount)::NUMERIC, 2)           AS total_revenue,
    ROUND(AVG(o.total_amount)::NUMERIC, 2)           AS avg_order_value,
    ROUND(SUM(o.total_amount)::NUMERIC / COUNT(DISTINCT c.id), 2) AS revenue_per_customer,
    CASE
        WHEN c.segment = 'platinum' THEN 'VIP — White Glove Service'
        WHEN c.segment = 'gold'     THEN 'Priority Support'
        WHEN c.segment = 'silver'   THEN 'Standard Plus'
        ELSE                             'Standard'
    END                                              AS service_tier
FROM customers c
JOIN orders    o ON o.customer_id = c.id
WHERE o.status NOT IN ('cancelled','refunded')
GROUP BY c.segment
HAVING COUNT(DISTINCT o.id) > 0
ORDER BY total_revenue DESC;
