---
title: ShopMart E-Commerce Analytics
emoji: 🛒
colorFrom: purple
colorTo: blue
sdk: static
pinned: false
license: mit
short_description: "Amazon-style analytics with RFM & SQL insights"
---

# 🛒 ShopMart E-Commerce Analytics Dashboard

> **Amazon-like backend analytics** — PostgreSQL · FastAPI · Interactive Dashboard

A fully interactive analytics dashboard demonstrating advanced SQL concepts through a beautiful dark-mode UI.

## ✨ Features

- 📅 **Year Filter** (2023 / 2024 / All Time) — KPIs, charts, and trends all update dynamically
- 📊 **Top N Selector** — Show Top 5 / 10 / 15 / 20 products instantly
- ⚙️ **Advanced Filters** — Filter by Category (Electronics, Clothing, Books…) and Brand (Apple, Samsung, Nike…)
- 🏷️ **Active Filter Chips** — See and remove active filters at a glance
- 📈 **Revenue Trend** with MoM growth using `LAG()` window function
- 🏆 **Top Products** ranked with `RANK() OVER (PARTITION BY category)`
- 👥 **RFM Customer Segmentation** — Champions, Loyal, At Risk, Hibernating
- 🤝 **Market Basket Analysis** — Frequently bought together with support/confidence/lift
- 💳 **Payment Analytics** — UPI, Credit Card, COD breakdown

## 🧠 SQL Concepts Showcased

| Concept | Example |
|---|---|
| Window Functions | `RANK()`, `LAG()`, `NTILE()`, `ROW_NUMBER()` |
| CTEs | RFM segmentation pipeline |
| Self JOIN | Market basket analysis |
| Correlated Subquery | Customers above average spend |
| GROUPING SETS | Brand + category rollup |
| Partial Indexes | `WHERE is_active = TRUE` |
| GIN Full-text | Product search |

## 🗄️ Database Schema

9 PostgreSQL tables: `categories`, `customers`, `products`, `orders`, `order_items`, `payments`, `product_views`, `reviews`, `coupons`

## 🚀 Full Stack Setup (Local)

```bash
# 1. PostgreSQL setup
psql -U postgres -c "CREATE DATABASE ecommerce_analytics;"
psql -U postgres -d ecommerce_analytics -f schema/01_create_tables.sql
psql -U postgres -d ecommerce_analytics -f schema/02_indexes.sql
psql -U postgres -d ecommerce_analytics -f data/03_seed_data.sql

# 2. FastAPI backend
cd backend && pip install -r requirements.txt
cp .env.example .env   # add your DB password
uvicorn app:app --reload --port 8000
```

**Note:** This Space runs in **Demo Mode** with realistic hardcoded data. Connect to a live PostgreSQL instance for real-time data.

---
Built for DBMS portfolio showcase · PostgreSQL + FastAPI + Vanilla JS
