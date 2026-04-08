-- ============================================================
-- INDEXES FOR QUERY OPTIMIZATION
-- Run AFTER 01_create_tables.sql
-- ============================================================

-- ── customers ──────────────────────────────────────────────
CREATE INDEX idx_customers_email      ON customers(email);
CREATE INDEX idx_customers_segment    ON customers(segment);
CREATE INDEX idx_customers_city       ON customers(city);
CREATE INDEX idx_customers_created    ON customers(created_at DESC);

-- ── products ───────────────────────────────────────────────
CREATE INDEX idx_products_category    ON products(category_id);
CREATE INDEX idx_products_brand       ON products(brand);
CREATE INDEX idx_products_price       ON products(price);
CREATE INDEX idx_products_rating      ON products(rating_avg DESC);
CREATE INDEX idx_products_active      ON products(id) WHERE is_active = TRUE;

-- Full-text search (GIN) on product name + description
CREATE INDEX idx_products_fts
    ON products USING GIN (to_tsvector('english', name || ' ' || COALESCE(description,'')));

-- Trigram index for ILIKE searches
CREATE INDEX idx_products_name_trgm   ON products USING GIN (name gin_trgm_ops);

-- ── orders ─────────────────────────────────────────────────
CREATE INDEX idx_orders_customer      ON orders(customer_id);
CREATE INDEX idx_orders_status        ON orders(status);
CREATE INDEX idx_orders_created       ON orders(created_at DESC);
CREATE INDEX idx_orders_cust_status   ON orders(customer_id, status);  -- composite

-- ── order_items ────────────────────────────────────────────
CREATE INDEX idx_oi_order_id          ON order_items(order_id);
CREATE INDEX idx_oi_product_id        ON order_items(product_id);
CREATE INDEX idx_oi_order_product     ON order_items(order_id, product_id); -- composite

-- ── payments ───────────────────────────────────────────────
CREATE INDEX idx_payments_order       ON payments(order_id);
CREATE INDEX idx_payments_status      ON payments(status);
CREATE INDEX idx_payments_method      ON payments(payment_method);
CREATE INDEX idx_payments_created     ON payments(created_at DESC);

-- ── product_views ──────────────────────────────────────────
CREATE INDEX idx_views_customer       ON product_views(customer_id);
CREATE INDEX idx_views_product        ON product_views(product_id);
CREATE INDEX idx_views_viewed_at      ON product_views(viewed_at DESC);
CREATE INDEX idx_views_cust_prod      ON product_views(customer_id, product_id); -- composite

-- ── reviews ────────────────────────────────────────────────
CREATE INDEX idx_reviews_product      ON reviews(product_id);
CREATE INDEX idx_reviews_customer     ON reviews(customer_id);
CREATE INDEX idx_reviews_rating       ON reviews(rating);

-- ── categories ─────────────────────────────────────────────
CREATE INDEX idx_categories_parent    ON categories(parent_id);
CREATE INDEX idx_categories_active    ON categories(id) WHERE is_active = TRUE;

-- ============================================================
-- EXPLAIN ANALYZE demo — paste into psql to see plan
-- ============================================================
/*
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT p.name, SUM(oi.total_price) AS revenue
FROM   order_items oi
JOIN   products    p  ON p.id  = oi.product_id
JOIN   orders      o  ON o.id  = oi.order_id
WHERE  o.status = 'delivered'
  AND  o.created_at >= NOW() - INTERVAL '90 days'
GROUP BY p.name
ORDER BY revenue DESC
LIMIT 10;
*/
