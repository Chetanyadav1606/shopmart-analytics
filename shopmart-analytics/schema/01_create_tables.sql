-- ============================================================
-- E-Commerce Analytics & Recommendation System
-- Database Schema — PostgreSQL 14+
-- Run Order: 01 → 02 → 03
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- ============================================================
-- 1. CATEGORIES (Self-referential hierarchy)
-- ============================================================
CREATE TABLE IF NOT EXISTS categories (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    slug        VARCHAR(100) UNIQUE NOT NULL,
    parent_id   INT REFERENCES categories(id) ON DELETE SET NULL,
    description TEXT,
    is_active   BOOLEAN DEFAULT TRUE,
    created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 2. CUSTOMERS
-- ============================================================
CREATE TABLE IF NOT EXISTS customers (
    id             SERIAL PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) UNIQUE NOT NULL,
    phone          VARCHAR(20),
    address        TEXT,
    city           VARCHAR(50),
    state          VARCHAR(50),
    country        VARCHAR(50)  DEFAULT 'India',
    postal_code    VARCHAR(10),
    date_of_birth  DATE,
    segment        VARCHAR(20)  DEFAULT 'bronze'
                   CHECK (segment IN ('bronze','silver','gold','platinum')),
    is_active      BOOLEAN DEFAULT TRUE,
    created_at     TIMESTAMPTZ DEFAULT NOW(),
    updated_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 3. PRODUCTS
-- ============================================================
CREATE TABLE IF NOT EXISTS products (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    slug            VARCHAR(200) UNIQUE NOT NULL,
    description     TEXT,
    price           DECIMAL(10,2) NOT NULL CHECK (price > 0),
    cost_price      DECIMAL(10,2)          CHECK (cost_price > 0),
    stock_quantity  INT DEFAULT 0          CHECK (stock_quantity >= 0),
    category_id     INT REFERENCES categories(id) ON DELETE SET NULL,
    brand           VARCHAR(100),
    sku             VARCHAR(50) UNIQUE NOT NULL,
    weight_kg       DECIMAL(5,2),
    rating_avg      DECIMAL(3,2) DEFAULT 0.00,
    review_count    INT          DEFAULT 0,
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 4. COUPONS
-- ============================================================
CREATE TABLE IF NOT EXISTS coupons (
    id               SERIAL PRIMARY KEY,
    code             VARCHAR(50) UNIQUE NOT NULL,
    description      TEXT,
    discount_type    VARCHAR(20) NOT NULL
                     CHECK (discount_type IN ('percentage','fixed')),
    discount_value   DECIMAL(10,2) NOT NULL,
    min_order_amount DECIMAL(10,2) DEFAULT 0,
    max_discount     DECIMAL(10,2),
    max_uses         INT,
    used_count       INT DEFAULT 0,
    valid_from       TIMESTAMPTZ,
    valid_until      TIMESTAMPTZ,
    is_active        BOOLEAN DEFAULT TRUE,
    created_at       TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 5. ORDERS
-- ============================================================
CREATE TABLE IF NOT EXISTS orders (
    id               SERIAL PRIMARY KEY,
    customer_id      INT NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
    status           VARCHAR(20) DEFAULT 'pending'
                     CHECK (status IN ('pending','confirmed','processing',
                                       'shipped','delivered','cancelled','refunded')),
    subtotal         DECIMAL(10,2) NOT NULL,
    discount_amount  DECIMAL(10,2) DEFAULT 0,
    tax_amount       DECIMAL(10,2) DEFAULT 0,
    shipping_amount  DECIMAL(10,2) DEFAULT 0,
    total_amount     DECIMAL(10,2) NOT NULL,
    shipping_address TEXT,
    shipping_city    VARCHAR(50),
    coupon_code      VARCHAR(50) REFERENCES coupons(code) ON DELETE SET NULL,
    notes            TEXT,
    created_at       TIMESTAMPTZ DEFAULT NOW(),
    updated_at       TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 6. ORDER ITEMS
-- ============================================================
CREATE TABLE IF NOT EXISTS order_items (
    id           SERIAL PRIMARY KEY,
    order_id     INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id   INT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    quantity     INT NOT NULL CHECK (quantity > 0),
    unit_price   DECIMAL(10,2) NOT NULL,
    discount     DECIMAL(10,2) DEFAULT 0,
    total_price  DECIMAL(10,2) GENERATED ALWAYS AS
                 (ROUND(quantity * unit_price - COALESCE(discount,0), 2)) STORED,
    created_at   TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 7. PAYMENTS
-- ============================================================
CREATE TABLE IF NOT EXISTS payments (
    id               SERIAL PRIMARY KEY,
    order_id         INT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    payment_method   VARCHAR(30) NOT NULL
                     CHECK (payment_method IN ('credit_card','debit_card','upi',
                                               'net_banking','cod','wallet','emi')),
    status           VARCHAR(20) DEFAULT 'pending'
                     CHECK (status IN ('pending','completed','failed','refunded')),
    amount           DECIMAL(10,2) NOT NULL,
    transaction_id   VARCHAR(100) UNIQUE,
    gateway          VARCHAR(50),
    created_at       TIMESTAMPTZ DEFAULT NOW(),
    processed_at     TIMESTAMPTZ
);

-- ============================================================
-- 8. PRODUCT VIEWS (Clickstream — powers recommendations)
-- ============================================================
CREATE TABLE IF NOT EXISTS product_views (
    id          SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(id) ON DELETE SET NULL,
    product_id  INT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    session_id  VARCHAR(100),
    source      VARCHAR(50), -- search | recommendation | category | direct
    viewed_at   TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 9. REVIEWS
-- ============================================================
CREATE TABLE IF NOT EXISTS reviews (
    id                   SERIAL PRIMARY KEY,
    customer_id          INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    product_id           INT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    order_id             INT REFERENCES orders(id) ON DELETE SET NULL,
    rating               INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    title                VARCHAR(200),
    comment              TEXT,
    is_verified_purchase BOOLEAN DEFAULT FALSE,
    helpful_count        INT DEFAULT 0,
    created_at           TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (customer_id, product_id)
);

-- ============================================================
-- TRIGGER: auto-update updated_at
-- ============================================================
CREATE OR REPLACE FUNCTION fn_update_timestamp()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_customers_updated_at
    BEFORE UPDATE ON customers
    FOR EACH ROW EXECUTE FUNCTION fn_update_timestamp();

CREATE TRIGGER trg_products_updated_at
    BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION fn_update_timestamp();

CREATE TRIGGER trg_orders_updated_at
    BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION fn_update_timestamp();

-- ============================================================
-- TRIGGER: update product rating_avg & review_count on new review
-- ============================================================
CREATE OR REPLACE FUNCTION fn_refresh_product_rating()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    UPDATE products
    SET rating_avg   = (SELECT ROUND(AVG(rating)::NUMERIC, 2) FROM reviews WHERE product_id = NEW.product_id),
        review_count = (SELECT COUNT(*)                        FROM reviews WHERE product_id = NEW.product_id)
    WHERE id = NEW.product_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_refresh_rating
    AFTER INSERT OR UPDATE ON reviews
    FOR EACH ROW EXECUTE FUNCTION fn_refresh_product_rating();
