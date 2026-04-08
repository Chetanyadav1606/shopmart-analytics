-- ============================================================
-- PRODUCT RECOMMENDATIONS — Market Basket Analysis
-- Concepts: Self-JOIN, CTEs, Window Functions, Association Rules
-- ============================================================

-- ──────────────────────────────────────────────────────────
-- Q1: Frequently Bought Together (Association Rules)
--     "Customers who bought A also bought B"
--     Concepts: Self-JOIN on order_items, COUNT, CTE
-- ──────────────────────────────────────────────────────────
WITH item_pairs AS (
    SELECT
        a.product_id                    AS product_a_id,
        b.product_id                    AS product_b_id,
        COUNT(DISTINCT a.order_id)      AS co_occurrence_count
    FROM order_items a
    JOIN order_items b
        ON  a.order_id  = b.order_id       -- same order
        AND a.product_id < b.product_id    -- avoid duplicates (A,B) and (B,A)
    GROUP BY a.product_id, b.product_id
    HAVING COUNT(DISTINCT a.order_id) >= 2
),
product_freq AS (
    -- How often each product sold (support denominator)
    SELECT product_id, COUNT(DISTINCT order_id) AS sold_in_orders
    FROM order_items
    GROUP BY product_id
)
SELECT
    pa.name                       AS product_a,
    pb.name                       AS product_b,
    ip.co_occurrence_count,
    fa.sold_in_orders             AS a_total_orders,
    fb.sold_in_orders             AS b_total_orders,
    -- Support: % of all orders containing BOTH
    ROUND(100.0 * ip.co_occurrence_count /
          (SELECT COUNT(DISTINCT id) FROM orders), 2)       AS support_pct,
    -- Confidence: P(B | A)  how often B bought given A was bought
    ROUND(100.0 * ip.co_occurrence_count / fa.sold_in_orders, 2) AS confidence_pct,
    -- Lift: > 1 means positive association
    ROUND((ip.co_occurrence_count::FLOAT / fa.sold_in_orders)
          / (fb.sold_in_orders::FLOAT /
             (SELECT COUNT(DISTINCT id) FROM orders)), 3)   AS lift
FROM item_pairs     ip
JOIN products       pa ON pa.id = ip.product_a_id
JOIN products       pb ON pb.id = ip.product_b_id
JOIN product_freq   fa ON fa.product_id = ip.product_a_id
JOIN product_freq   fb ON fb.product_id = ip.product_b_id
ORDER BY lift DESC, co_occurrence_count DESC
LIMIT 30;


-- ──────────────────────────────────────────────────────────
-- Q2: Collaborative Filtering — "Customers Like You Bought"
--     Find customers similar to customer X based on products viewed
-- ──────────────────────────────────────────────────────────
-- Replace :target_customer_id with actual ID (e.g. 1)
WITH target_products AS (
    SELECT DISTINCT product_id
    FROM   product_views
    WHERE  customer_id = 1   -- <-- change this to target customer
),
similar_customers AS (
    SELECT
        pv.customer_id,
        COUNT(DISTINCT pv.product_id)   AS shared_interests,
        COUNT(DISTINCT tp.product_id)   AS target_product_count
    FROM product_views pv
    JOIN target_products tp ON tp.product_id = pv.product_id
    WHERE pv.customer_id <> 1          -- <-- same customer
    GROUP BY pv.customer_id
    HAVING COUNT(DISTINCT pv.product_id) >= 2
),
similar_customer_purchases AS (
    SELECT DISTINCT
        oi.product_id,
        COUNT(sc.customer_id) AS bought_by_similar_customers
    FROM similar_customers sc
    JOIN orders      o  ON o.customer_id = sc.customer_id
    JOIN order_items oi ON oi.order_id   = o.id
    WHERE o.status NOT IN ('cancelled','refunded')
      AND oi.product_id NOT IN (SELECT product_id FROM target_products)
    GROUP BY oi.product_id
)
SELECT
    p.name            AS recommended_product,
    p.brand,
    p.price,
    p.rating_avg,
    scp.bought_by_similar_customers AS recommendation_score
FROM similar_customer_purchases scp
JOIN products p ON p.id = scp.product_id
WHERE p.is_active = TRUE
ORDER BY recommendation_score DESC, p.rating_avg DESC
LIMIT 10;


-- ──────────────────────────────────────────────────────────
-- Q3: Category Affinity — Cross-Category Purchasing Patterns
--     Which categories are often purchased together?
-- ──────────────────────────────────────────────────────────
WITH order_categories AS (
    SELECT
        oi.order_id,
        c.name AS category
    FROM order_items oi
    JOIN products    p  ON p.id  = oi.product_id
    JOIN categories  c  ON c.id  = p.category_id
    WHERE c.parent_id IS NOT NULL    -- leaf categories only
)
SELECT
    a.category          AS category_a,
    b.category          AS category_b,
    COUNT(DISTINCT a.order_id) AS orders_together,
    ROUND(100.0 * COUNT(DISTINCT a.order_id) /
          (SELECT COUNT(DISTINCT id) FROM orders), 2) AS support_pct
FROM order_categories a
JOIN order_categories b
    ON  a.order_id = b.order_id
    AND a.category < b.category
GROUP BY a.category, b.category
HAVING COUNT(DISTINCT a.order_id) >= 3
ORDER BY orders_together DESC;


-- ──────────────────────────────────────────────────────────
-- Q4: "Also Viewed" Recommendation (view-based)
--     Products co-viewed in same session
-- ──────────────────────────────────────────────────────────
WITH session_pairs AS (
    SELECT
        a.product_id    AS product_a_id,
        b.product_id    AS product_b_id,
        COUNT(*)        AS co_view_count
    FROM product_views a
    JOIN product_views b
        ON  a.session_id  = b.session_id
        AND a.product_id  < b.product_id
    GROUP BY a.product_id, b.product_id
    HAVING COUNT(*) >= 5
)
SELECT
    pa.name        AS product_a,
    pb.name        AS product_b,
    sp.co_view_count
FROM session_pairs  sp
JOIN products       pa ON pa.id = sp.product_a_id
JOIN products       pb ON pb.id = sp.product_b_id
ORDER BY co_view_count DESC
LIMIT 20;


-- ──────────────────────────────────────────────────────────
-- Q5: Popular Products Not Yet Bought By a Customer
--     Classic "You Might Like" recommendation
-- ──────────────────────────────────────────────────────────
-- Find top-selling products customer_id=5 has not bought yet
SELECT
    p.id,
    p.name,
    p.brand,
    p.price,
    p.rating_avg,
    sold_stats.units_sold
FROM products p
JOIN (
    SELECT
        oi.product_id,
        SUM(oi.quantity) AS units_sold
    FROM order_items oi
    JOIN orders      o  ON o.id = oi.order_id
    WHERE o.status NOT IN ('cancelled','refunded')
    GROUP BY oi.product_id
) AS sold_stats ON sold_stats.product_id = p.id
WHERE p.is_active = TRUE
  AND NOT EXISTS (
        -- Exclude products already bought by this customer
        SELECT 1
        FROM   order_items oi2
        JOIN   orders      o2 ON o2.id = oi2.order_id
        WHERE  o2.customer_id = 5            -- <-- target customer
          AND  oi2.product_id = p.id
          AND  o2.status NOT IN ('cancelled','refunded')
  )
ORDER BY sold_stats.units_sold DESC, p.rating_avg DESC
LIMIT 10;
