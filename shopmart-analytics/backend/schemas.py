"""
schemas.py — Pydantic response models
"""
from pydantic import BaseModel
from typing import Optional
from datetime import datetime, date


# ── Products ──────────────────────────────────────────────
class ProductBase(BaseModel):
    id: int
    name: str
    brand: Optional[str]
    price: float
    cost_price: Optional[float]
    stock_quantity: int
    category: Optional[str]
    rating_avg: float
    review_count: int
    is_active: bool


class TopProduct(BaseModel):
    product_id: int
    product_name: str
    brand: Optional[str]
    category: str
    times_ordered: int
    units_sold: int
    total_revenue: float
    avg_selling_price: float
    overall_rank: int
    category_rank: int
    revenue_share_pct: float


# ── Customers ─────────────────────────────────────────────
class CustomerDetail(BaseModel):
    id: int
    name: str
    email: str
    city: Optional[str]
    segment: str
    total_orders: int
    lifetime_value: float
    avg_order_value: float
    first_order_date: Optional[date]
    last_order_date: Optional[date]
    days_since_last_order: Optional[int]


class RFMSegment(BaseModel):
    rfm_segment: str
    customer_count: int
    avg_recency_days: float
    avg_orders: float
    avg_lifetime_value: float
    total_segment_revenue: float
    pct_of_customers: float


# ── Orders ────────────────────────────────────────────────
class OrderSummary(BaseModel):
    order_id: int
    customer: str
    order_date: Optional[date]
    order_status: str
    total_amount: float
    payment_method: Optional[str]
    payment_status: Optional[str]


# ── Analytics ─────────────────────────────────────────────
class MonthlyRevenue(BaseModel):
    period: str
    total_orders: int
    unique_customers: int
    revenue: float
    avg_order_value: float
    mom_growth_pct: Optional[float]
    running_total: float


class PaymentBreakdown(BaseModel):
    payment_method: str
    total_transactions: int
    total_amount: float
    avg_amount: float
    pct_share: float
    completed: int
    failed: int
    refunded: int


class CityRevenue(BaseModel):
    city: str
    total_orders: int
    customers: int
    total_revenue: float
    avg_order_value: float
    revenue_rank: int


class FrequentPair(BaseModel):
    product_a: str
    product_b: str
    co_occurrence_count: int
    support_pct: float
    confidence_pct: float
    lift: float


class KPISummary(BaseModel):
    total_revenue: float
    total_orders: int
    total_customers: int
    avg_order_value: float
    delivered_orders: int
    cancelled_orders: int
    total_products: int
    avg_rating: float
