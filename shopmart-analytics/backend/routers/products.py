"""routers/products.py"""
from fastapi import APIRouter, Query, HTTPException
from database import query

router = APIRouter()


@router.get("/", summary="List all active products with optional search")
def list_products(
    search: str = Query(None),
    category_id: int = Query(None),
    brand: str = Query(None),
    min_price: float = Query(None),
    max_price: float = Query(None),
    sort_by: str = Query("rating_avg", regex="^(price|rating_avg|review_count|name)$"),
    limit: int = Query(20, le=100),
    offset: int = Query(0),
):
    conditions = ["p.is_active = TRUE"]
    params: list = []

    if search:
        conditions.append(
            "to_tsvector('english', p.name || ' ' || COALESCE(p.description,'')) "
            "@@ plainto_tsquery('english', %s)"
        )
        params.append(search)
    if category_id:
        conditions.append("p.category_id = %s")
        params.append(category_id)
    if brand:
        conditions.append("LOWER(p.brand) = LOWER(%s)")
        params.append(brand)
    if min_price is not None:
        conditions.append("p.price >= %s")
        params.append(min_price)
    if max_price is not None:
        conditions.append("p.price <= %s")
        params.append(max_price)

    where = "WHERE " + " AND ".join(conditions)
    sql = f"""
        SELECT
            p.id, p.name, p.brand, p.price, p.cost_price,
            p.stock_quantity, c.name AS category,
            p.rating_avg, p.review_count, p.sku, p.is_active, p.created_at
        FROM products   p
        JOIN categories c ON c.id = p.category_id
        {where}
        ORDER BY p.{sort_by} DESC
        LIMIT %s OFFSET %s
    """
    params += [limit, offset]
    return query(sql, tuple(params))


@router.get("/{product_id}", summary="Get product detail with reviews")
def get_product(product_id: int):
    rows = query(
        """
        SELECT p.*, c.name AS category,
               (SELECT json_agg(json_build_object(
                   'rating', r.rating, 'title', r.title,
                   'comment', r.comment, 'verified', r.is_verified_purchase,
                   'customer', cu.first_name || ' ' || cu.last_name,
                   'date', r.created_at::DATE
               ) ORDER BY r.created_at DESC)
                FROM reviews r
                JOIN customers cu ON cu.id = r.customer_id
                WHERE r.product_id = p.id
                LIMIT 10
               ) AS reviews
        FROM products   p
        JOIN categories c ON c.id = p.category_id
        WHERE p.id = %s
        """,
        (product_id,),
    )
    if not rows:
        raise HTTPException(404, "Product not found")
    return rows[0]
