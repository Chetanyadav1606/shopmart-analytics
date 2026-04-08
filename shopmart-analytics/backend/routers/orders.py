"""routers/orders.py"""
from fastapi import APIRouter, Query, HTTPException
from database import query

router = APIRouter()


@router.get("/", summary="List orders with customer + payment info")
def list_orders(
    status: str = Query(None),
    customer_id: int = Query(None),
    limit: int = Query(20, le=200),
    offset: int = Query(0),
):
    conds = []
    params: list = []
    if status:
        conds.append("o.status = %s")
        params.append(status)
    if customer_id:
        conds.append("o.customer_id = %s")
        params.append(customer_id)

    where = ("WHERE " + " AND ".join(conds)) if conds else ""
    sql = f"""
        SELECT
            o.id                                    AS order_id,
            c.first_name || ' ' || c.last_name      AS customer,
            c.email,
            o.created_at::DATE                      AS order_date,
            o.status                                AS order_status,
            o.total_amount,
            py.payment_method,
            py.status                               AS payment_status
        FROM orders    o
        JOIN customers c  ON c.id   = o.customer_id
        LEFT JOIN payments py ON py.order_id = o.id
        {where}
        ORDER BY o.created_at DESC
        LIMIT %s OFFSET %s
    """
    params += [limit, offset]
    return query(sql, tuple(params))


@router.get("/{order_id}", summary="Order detail with all line items")
def get_order(order_id: int):
    rows = query(
        """
        SELECT o.*, c.first_name || ' ' || c.last_name AS customer_name,
               c.email, py.payment_method, py.status AS payment_status,
               py.transaction_id, py.gateway
        FROM orders    o
        JOIN customers c  ON c.id = o.customer_id
        LEFT JOIN payments py ON py.order_id = o.id
        WHERE o.id = %s
        """,
        (order_id,),
    )
    if not rows:
        raise HTTPException(404, "Order not found")
    order = rows[0]
    order["items"] = query(
        """
        SELECT oi.quantity, oi.unit_price, oi.discount, oi.total_price,
               p.name AS product_name, p.brand, p.sku
        FROM order_items oi
        JOIN products    p ON p.id = oi.product_id
        WHERE oi.order_id = %s
        """,
        (order_id,),
    )
    return order


@router.get("/status/summary", summary="Order count grouped by status")
def order_status_summary():
    return query(
        """
        SELECT status, COUNT(*) AS count,
               ROUND(SUM(total_amount)::NUMERIC, 2) AS total_amount
        FROM orders
        GROUP BY status
        ORDER BY count DESC
        """
    )
