# ER Diagram — E-Commerce Analytics System

## Entity Relationship Diagram (Crow's Foot Notation)

```
┌─────────────┐         ┌──────────────────┐         ┌─────────────┐
│  categories │         │     products      │         │  customers  │
│─────────────│         │──────────────────│         │─────────────│
│ PK id       │◄──┐     │ PK id            │         │ PK id       │
│    name     │   │     │ FK category_id ──┼─────────┤    email    │
│    slug     │   │     │    name          │         │    segment  │
│ FK parent_id├───┘     │    price         │         │    city     │
│    is_active│         │    cost_price    │         │    created_at│
└─────────────┘         │    stock_qty     │         └──────┬──────┘
                        │    rating_avg    │                │
                        │    sku           │                │ 1
                        └────────┬─────────┘                │
                                 │                          │ N
                                 │ 1                 ┌──────▼──────┐
                                 │                   │    orders   │
                                 │ N                 │─────────────│
                         ┌───────▼──────┐            │ PK id       │
                         │ order_items  │            │ FK customer_id
                         │─────────────│            │    status   │
                         │ PK id        │            │ total_amount│
                         │ FK order_id ─┼────────────┤ FK coupon  │
                         │ FK product_id│            └──────┬──────┘
                         │    quantity  │                   │ 1
                         │    unit_price│                   │
                         │ total_price* │            ┌──────▼──────┐
                         └─────────────┘            │  payments   │
                                                    │─────────────│
                                                    │ PK id       │
                                                    │ FK order_id │
                                                    │ payment_method│
                                                    │    status   │
                                                    │ transaction_id│
                                                    └─────────────┘

┌──────────────┐      ┌───────────────┐      ┌──────────────┐
│    reviews   │      │ product_views │      │   coupons    │
│──────────────│      │───────────────│      │──────────────│
│ PK id        │      │ PK id         │      │ PK id        │
│ FK customer_id│     │ FK customer_id│      │    code      │
│ FK product_id│      │ FK product_id │      │ discount_type│
│ FK order_id  │      │    session_id │      │ discount_val │
│    rating    │      │    source     │      │ valid_until  │
│    comment   │      │    viewed_at  │      └──────────────┘
│ UNIQUE(c,p)  │      └───────────────┘
└──────────────┘

* total_price is a GENERATED ALWAYS AS (qty * unit_price - discount) STORED column
```

---

## Cardinality

| Relationship | Type | Notes |
|---|---|---|
| category → products | 1 : N | One category has many products |
| category → category | 1 : N (self) | Parent-child hierarchy |
| customer → orders | 1 : N | One customer, many orders |
| order → order_items | 1 : N | One order, many line items |
| product → order_items | 1 : N | One product in many orders |
| order → payment | 1 : 1 | One payment per order |
| customer → reviews | 1 : N | UNIQUE(customer, product) enforced |
| customer → product_views | 1 : N | Clickstream events |

---

## Key Design Decisions

### 1. Self-Referential Categories
```sql
categories.parent_id → categories.id (ON DELETE SET NULL)
```
Allows infinite category depth (Electronics → Smartphones → Flagship).

### 2. GENERATED Column for Total Price
```sql
total_price DECIMAL(10,2) GENERATED ALWAYS AS
    (ROUND(quantity * unit_price - COALESCE(discount, 0), 2)) STORED
```
Computed at write time, indexed-able, always consistent.

### 3. Trigger-Based Rating Updates
```sql
-- After every INSERT/UPDATE on reviews, recalculate product rating
AFTER INSERT OR UPDATE ON reviews
    → UPDATE products SET rating_avg, review_count
```
Denormalised for read performance (no costly AVG on every product page load).

### 4. Segment Enum on Customers
```sql
segment VARCHAR(20) CHECK (segment IN ('bronze','silver','gold','platinum'))
```
Allows fast filtering and indexing. Updated by business logic / RFM job.

### 5. Unique Review Constraint
```sql
UNIQUE(customer_id, product_id)
```
Prevents review bombing. Uses `ON CONFLICT DO NOTHING` in seed script.

### 6. Product Views Table
Separate from orders — captures browse behaviour (not just purchases).
Powers collaborative filtering and "also viewed" recommendations.

---

## Normalisation Level
- **3NF** throughout — no transitive dependencies
- Intentional denormalisation: `rating_avg`, `review_count` stored on products
  (updated by trigger) to avoid N+1 queries on product listing pages
