"""
app.py — FastAPI main entry point
Usage:  uvicorn app:app --reload --port 8000
Docs:   http://localhost:8000/docs
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

from database import init_pool, close_pool
from routers import analytics, products, customers, orders


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_pool()
    yield
    close_pool()


app = FastAPI(
    title="🛒 E-Commerce Analytics API",
    description=(
        "Amazon-like backend analytics system. "
        "Powered by PostgreSQL with window functions, CTEs, and RFM segmentation."
    ),
    version="1.0.0",
    lifespan=lifespan,
)

# Allow dashboard (index.html opened from file://) to call API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(analytics.router,  prefix="/api/analytics",  tags=["Analytics"])
app.include_router(products.router,   prefix="/api/products",   tags=["Products"])
app.include_router(customers.router,  prefix="/api/customers",  tags=["Customers"])
app.include_router(orders.router,     prefix="/api/orders",     tags=["Orders"])


@app.get("/", tags=["Health"])
def root():
    return {
        "status": "ok",
        "message": "E-Commerce Analytics API",
        "docs": "/docs",
    }


@app.get("/health", tags=["Health"])
def health():
    from database import query
    result = query("SELECT NOW() AS server_time, version() AS pg_version")
    return result[0] if result else {"error": "DB unreachable"}
