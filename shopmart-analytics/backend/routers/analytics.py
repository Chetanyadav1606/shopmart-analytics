"""
routers/analytics.py — Analytics endpoints
All queries mirror the SQL in analytics/04_sales_analytics.sql etc.
"""
from fastapi import APIRouter, Query
from database import query
from schemas import (
    MonthlyRevenue, PaymentBreakdown, CityRevenue,
    FrequentPair, KPISummary, RFMSegment, TopProduct
)

router = APIRouter()


# ── KPI Summary ───────────────────────────────────────────
@router.get("/kpis", response_model=KPISummary, summary="Overall KPI dashboard metrics")
def get_kpis():
    sql = """
        SELECT
            ROUND(SUM(o.total_amount)::NUMERIC, 2)         AS total_revenue,
            COUNT(DISTINCT o.id)                            AS total_orders,
            COUNT(DISTINCT o.customer_id)                   AS total_customers,
            ROUND(AVG(o.total_amount)::NUMERIC, 2)          AS avg_order_value,
            COUNT(*) FILTER (WHERE o.status = 'delivered')  AS delivered_orders,
            COUNT(*) FILTER (WHERE o.status = 'cancelled')  AS cancelled_orders,
            (SELECT COUNT(*) FROM products WHERE is_active)::INT AS total_products,
            ROUND((SELECT AVG(rating) FROM reviews)::NUMERIC, 2) AS avg_rating
        FROM orders o
        WHERE o.status NOT IN ('cancelled','refunded')
    """
    return query(sql)[0]


# ── Monthly Revenue Trend ─────────────────────────────────
@router.get("/monthly-revenue", response_model=list[MonthlyRevenue],
            summary="Monthly revenue with MoM growth (LAG window function)")
def monthly_revenue():
    sql = """
        WITH monthly AS (
            SELECT
                DATE_TRUNC('month', created_at)         AS month,
                COUNT(DISTINCT id)                       AS total_orders,
                COUNT(DISTINCT customer_id)              AS unique_customers,
                ROUND(SUM(total_amount)::NUMERIC, 2)     AS revenue,
                ROUND(AVG(total_amount)::NUMERIC, 2)     AS avg_order_value
            FROM orders
            WHERE status NOT IN ('cancelled','refunded')
            GROUP BY DATE_TRUNC('month', created_at)
        )
        SELECT
            TO_CHAR(month, 'Mon YYYY')                   AS period,
            total_orders,
            unique_customers,
            revenue,
            avg_order_value,
            ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
                  / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 2) AS mom_growth_pct,
            SUM(revenue) OVER (ORDER BY month
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
        FROM monthly
        ORDER BY month
    """
    return query(sql)


# ── Top Products ──────────────────────────────────────────
@router.get("/top-products", response_model=list[TopProduct],
            summary="Top products by revenue with RANK() per category")
def top_products(limit: int = Query(10, ge=1, le=50)):
    sql = """
        WITH pr AS (
            SELECT
                p.id,
                p.name                                   AS product_name,
                p.brand,
                c.name                                   AS category,
                COUNT(oi.id)                             AS times_ordered,
                SUM(oi.quantity)                         AS units_sold,
                ROUND(SUM(oi.total_price)::NUMERIC, 2)  AS total_revenue,
                ROUND(AVG(oi.unit_price)::NUMERIC, 2)   AS avg_selling_price
            FROM order_items oi
            JOIN products   p  ON p.id  = oi.product_id
            JOIN categories c  ON c.id  = p.category_id
            JOIN orders     o  ON o.id  = oi.order_id
            WHERE o.status NOT IN ('cancelled','refunded')
            GROUP BY p.id, p.name, p.brand, c.name
        )
        SELECT
            id                                           AS product_id,
            product_name, brand, category,
            times_ordered, units_sold, total_revenue, avg_selling_price,
            RANK() OVER (ORDER BY total_revenue DESC)                       AS overall_rank,
            RANK() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS category_rank,
            ROUND(100.0 * total_revenue / SUM(total_revenue) OVER (), 2)   AS revenue_share_pct
        FROM pr
        ORDER BY overall_rank
        LIMIT %s
    """
    return query(sql, (limit,))


# ── RFM Segments ──────────────────────────────────────────
@router.get("/rfm-segments", response_model=list[RFMSegment],
            summary="RFM customer segmentation using NTILE window function")
def rfm_segments():
    sql = """
        WITH raw AS (
            SELECT
                c.id,
                EXTRACT(DAY FROM NOW() - MAX(o.created_at))::INT  AS recency_days,
                COUNT(DISTINCT o.id)                               AS frequency,
                ROUND(SUM(o.total_amount)::NUMERIC, 2)             AS monetary
            FROM customers c
            JOIN orders    o ON o.customer_id = c.id
            WHERE o.status NOT IN ('cancelled','refunded')
            GROUP BY c.id
        ),
        scored AS (
            SELECT *,
                NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
                NTILE(5) OVER (ORDER BY frequency    ASC)  AS f_score,
                NTILE(5) OVER (ORDER BY monetary     ASC)  AS m_score
            FROM raw
        ),
        segmented AS (
            SELECT *,
                CASE
                    WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
                    WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
                    WHEN r_score >= 4 AND f_score <= 2               THEN 'New Customers'
                    WHEN r_score >= 3 AND m_score >= 3               THEN 'Potential Loyalists'
                    WHEN r_score <= 2 AND f_score >= 4               THEN 'At Risk'
                    WHEN r_score = 1  AND f_score >= 4               THEN 'Lost Champions'
                    WHEN r_score <= 2 AND f_score <= 2               THEN 'Hibernating'
                    ELSE 'Needs Attention'
                END AS rfm_segment
            FROM scored
        )
        SELECT
            rfm_segment,
            COUNT(*)                                      AS customer_count,
            ROUND(AVG(recency_days)::NUMERIC, 1)          AS avg_recency_days,
            ROUND(AVG(frequency)::NUMERIC, 2)             AS avg_orders,
            ROUND(AVG(monetary)::NUMERIC, 2)              AS avg_lifetime_value,
            ROUND(SUM(monetary)::NUMERIC, 2)              AS total_segment_revenue,
            ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS pct_of_customers
        FROM segmented
        GROUP BY rfm_segment
        ORDER BY avg_lifetime_value DESC
    """
    return query(sql)


# ── Payment Breakdown ─────────────────────────────────────
@router.get("/payment-breakdown", response_model=list[PaymentBreakdown],
            summary="Payment method distribution with success/fail rates")
def payment_breakdown():
    sql = """
        SELECT
            payment_method,
            COUNT(*)                                             AS total_transactions,
            ROUND(SUM(amount)::NUMERIC, 2)                      AS total_amount,
            ROUND(AVG(amount)::NUMERIC, 2)                      AS avg_amount,
            ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2)   AS pct_share,
            COUNT(*) FILTER (WHERE status = 'completed')         AS completed,
            COUNT(*) FILTER (WHERE status = 'failed')            AS failed,
            COUNT(*) FILTER (WHERE status = 'refunded')          AS refunded
        FROM payments
        GROUP BY payment_method
        ORDER BY total_amount DESC
    """
    return query(sql)


# ── City Revenue ──────────────────────────────────────────
@router.get("/city-revenue", response_model=list[CityRevenue],
            summary="City-wise revenue leaderboard")
def city_revenue():
    sql = """
        SELECT
            shipping_city                                  AS city,
            COUNT(DISTINCT id)                             AS total_orders,
            COUNT(DISTINCT customer_id)                    AS customers,
            ROUND(SUM(total_amount)::NUMERIC, 2)           AS total_revenue,
            ROUND(AVG(total_amount)::NUMERIC, 2)           AS avg_order_value,
            RANK() OVER (ORDER BY SUM(total_amount) DESC)  AS revenue_rank
        FROM orders
        WHERE status NOT IN ('cancelled','refunded')
          AND shipping_city IS NOT NULL
        GROUP BY shipping_city
        ORDER BY total_revenue DESC
    """
    return query(sql)


# ── Frequently Bought Together ────────────────────────────
@router.get("/frequently-bought-together", response_model=list[FrequentPair],
            summary="Market basket analysis — association rules with lift")
def frequently_bought_together(limit: int = Query(15, ge=5, le=50)):
    sql = """
        WITH pairs AS (
            SELECT
                a.product_id    AS product_a_id,
                b.product_id    AS product_b_id,
                COUNT(DISTINCT a.order_id) AS co_count
            FROM order_items a
            JOIN order_items b
                ON  a.order_id   = b.order_id
                AND a.product_id < b.product_id
            GROUP BY a.product_id, b.product_id
            HAVING COUNT(DISTINCT a.order_id) >= 2
        ),
        freq AS (
            SELECT product_id, COUNT(DISTINCT order_id) AS sold
            FROM order_items GROUP BY product_id
        ),
        total_orders AS (SELECT COUNT(DISTINCT id) AS n FROM orders)
        SELECT
            pa.name                                                    AS product_a,
            pb.name                                                    AS product_b,
            p.co_count                                                 AS co_occurrence_count,
            ROUND(100.0 * p.co_count / t.n, 2)                        AS support_pct,
            ROUND(100.0 * p.co_count / fa.sold, 2)                    AS confidence_pct,
            ROUND((p.co_count::FLOAT / fa.sold)
                  / (fb.sold::FLOAT / t.n), 3)                        AS lift
        FROM pairs p
        JOIN products   pa ON pa.id = p.product_a_id
        JOIN products   pb ON pb.id = p.product_b_id
        JOIN freq       fa ON fa.product_id = p.product_a_id
        JOIN freq       fb ON fb.product_id = p.product_b_id
        CROSS JOIN total_orders t
        ORDER BY lift DESC, co_occurrence_count DESC
        LIMIT %s
    """
    return query(sql, (limit,))
