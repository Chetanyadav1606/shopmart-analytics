"""routers/customers.py"""
from fastapi import APIRouter, Query, HTTPException
from database import query

router = APIRouter()


@router.get("/", summary="List customers with lifetime value stats")
def list_customers(
    segment: str = Query(None, regex="^(bronze|silver|gold|platinum)$"),
    city: str = Query(None),
    limit: int = Query(20, le=200),
    offset: int = Query(0),
):
    conds = ["o.status NOT IN ('cancelled','refunded')"]
    params: list = []
    if segment:
        conds.append("c.segment = %s")
        params.append(segment)
    if city:
        conds.append("LOWER(c.city) = LOWER(%s)")
        params.append(city)

    where = "AND " + " AND ".join(conds) if conds else ""
    sql = f"""
        SELECT
            c.id, c.first_name || ' ' || c.last_name AS name,
            c.email, c.city, c.segment,
            COUNT(DISTINCT o.id)                        AS total_orders,
            ROUND(SUM(o.total_amount)::NUMERIC, 2)      AS lifetime_value,
            ROUND(AVG(o.total_amount)::NUMERIC, 2)      AS avg_order_value,
            MIN(o.created_at)::DATE                     AS first_order_date,
            MAX(o.created_at)::DATE                     AS last_order_date,
            EXTRACT(DAY FROM NOW() - MAX(o.created_at))::INT AS days_since_last_order
        FROM customers c
        JOIN orders    o ON o.customer_id = c.id
        WHERE c.is_active = TRUE {where}
        GROUP BY c.id, c.first_name, c.last_name, c.email, c.city, c.segment
        ORDER BY lifetime_value DESC
        LIMIT %s OFFSET %s
    """
    params += [limit, offset]
    return query(sql, tuple(params))


@router.get("/{customer_id}", summary="Customer profile with order history")
def get_customer(customer_id: int):
    rows = query("SELECT * FROM customers WHERE id = %s", (customer_id,))
    if not rows:
        raise HTTPException(404, "Customer not found")
    customer = rows[0]
    customer["orders"] = query(
        """
        SELECT o.id, o.status, o.total_amount, o.created_at::DATE AS date,
               COUNT(oi.id) AS item_count
        FROM orders o
        JOIN order_items oi ON oi.order_id = o.id
        WHERE o.customer_id = %s
        GROUP BY o.id, o.status, o.total_amount, o.created_at
        ORDER BY o.created_at DESC
        LIMIT 20
        """,
        (customer_id,),
    )
    return customer
