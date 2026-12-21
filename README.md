<h1 align="center">🍽️ Food Delivery & Ad Campaign Analytics</h1>

<p align="center">
  <b>An end-to-end SQL project: build the data, clean it, analyse it, package it.</b><br>
  Synthetic food delivery orders + restaurant ad campaigns, analysed in MySQL 8.0
</p>

<p align="center">
  <img src="https://img.shields.io/badge/MySQL-8.0-1f7a4d?logo=mysql&logoColor=white" alt="MySQL 8.0">
  <img src="https://img.shields.io/badge/Data-Synthetic-2e9e6a" alt="Synthetic data">
  <img src="https://img.shields.io/badge/Rows-5%2C000%20orders-1f7a4d" alt="5000 orders">
  <img src="https://img.shields.io/badge/Status-SQL%20complete%20%7C%20Tableau%20next-8fd3ae" alt="Status">
</p>

---

## 📌 At a Glance

| | |
|---|---|
| **Customers** | 1,000 |
| **Restaurants** | 50 across 5 cities, 6 cuisines |
| **Orders** | 5,000 (Jan to Dec 2024) |
| **Ad campaigns** | 20, with 936 daily performance rows |
| **Delivered revenue** | ₹19,07,226.27 |
| **Cancellation rate** | 10.06% |
| **Data issues found and fixed** | 401 orders before signup, 82 overspend days |

---

## 🎯 Business Questions

1. How much revenue do we earn, and where does it come from (city, cuisine, restaurant)?
2. How does revenue move month to month?
3. Which ad campaigns perform well (CTR, CPC, ROAS), and which lose money?
4. How many customers come back, and how does retention look by signup month?
5. Do restaurants running ads earn more than those without?

---

## 🗂️ Data Model

```mermaid
erDiagram
    customers  ||--o{ orders : places
    restaurants ||--o{ orders : receives
    restaurants ||--o{ campaigns : runs
    campaigns  ||--o{ campaign_daily : "tracked daily in"

    customers {
        int customer_id PK
        varchar city
        date signup_date
    }
    restaurants {
        int restaurant_id PK
        varchar restaurant_name
        varchar city
        varchar cuisine
        decimal rating
        date onboard_date
    }
    orders {
        int order_id PK
        int customer_id FK
        int restaurant_id FK
        date order_date
        varchar order_status
        decimal order_value
    }
    campaigns {
        int campaign_id PK
        int restaurant_id FK
        date start_date
        date end_date
        int daily_budget
    }
    campaign_daily {
        int campaign_id PK
        date report_date PK
        int impressions
        int clicks
        decimal spend
        int ad_orders
        decimal ad_revenue
    }
```

**Data source:** no real data is used. All tables are generated with SQL only, using a helper `numbers` table (1 to 10,000) built from a `digits` table (0 to 9) with cross joins, plus `RAND()`, `ELT`, `MOD` and `FLOOR`.

---

## 📊 Key Insights

> Numbers below come from one run of the script. `RAND()` creates new data on every run, so a rerun gives different figures.

### Revenue over time

![Monthly revenue](images/monthly_revenue.png)

- Revenue peaks in **July (₹2,14,858.86)** and is lowest in **February (₹1,11,493.90)**.
- Biggest monthly rise: **March, +29.72%**. Biggest fall: **October, −18.61%**.
- Revenue is not a steady climb: it rises till July, then falls and recovers by December (+17.42%).

### Revenue by city

![Revenue by city](images/revenue_by_city.png)

- **Delhi leads** with 920 delivered orders and ₹4,37,886.84. **Hyderabad is lowest** with 733 orders and ₹3,49,544.87.
- Delhi earns about 25% more than Hyderabad.

### Cuisine and restaurants

- **Mughlai** is the top cuisine (718 orders, ₹3,40,902.33). **Japanese** is the lowest (620 orders, ₹2,92,614.24).
- Mughlai and Chinese have 9 restaurants each, the other cuisines have 8. So part of their lead is simply more restaurants.
- Top restaurant overall: **Restaurant 4, Kolkata** (110 orders, ₹54,241.37).
- Order status: 3,997 Delivered, 503 Cancelled, 500 Pending.

### Ad campaign performance

- Across 20 campaigns, CTR stays in a narrow band of **2.68% to 3.24%**, and CPC between **₹4.32 and ₹6.73**.
- Best ROAS: **Campaign 11 (10.08)**, then Campaign 16 (10.00). Campaign 16 also has the lowest CPC (₹4.32). Lowest ROAS: **Campaign 3 (6.32)**.
- These ROAS values are taken before 5 campaigns were weakened on purpose (see below).

### Loss-making campaigns

![Loss-making campaigns](images/loss_making_campaigns.png)

- After weakening campaigns 1, 3, 7, 9 and 13, all five spend more than they earn. Total loss: **₹1,21,852.82**.
- The biggest loss is **Campaign 3 (Restaurant 31, Mumbai): ₹31,493.49**.

### Customers and retention

- Of 978 customers with a delivered order, **901 (92.1%) are repeat** and 77 are one-time.
- The January cohort is the largest (198 customers); the December cohort is the smallest (8).
- Retention (share of a cohort ordering again in a later month) mostly stays between **20% and 40%**, with a range of 17.70% to 51.61%. It does not drop steadily, because orders are random.

### Restaurants with ads vs without ads

| | Restaurants | Avg delivered orders | Avg revenue |
|---|---|---|---|
| With ads | 16 | 80.8 | ₹38,243.11 |
| Without ads | 34 | 79.6 | ₹38,098.13 |

Restaurants with ads earn only about 0.4% more. In this data, ads show no real lift, which is expected because orders were generated without any link to ads.

---

## 🧹 Data Quality Checks

| Check | Before fix | After fix |
|---|---|---|
| Orders dated before customer signup | 401 | 0 |
| Campaign days where spend > daily budget | 82 | 0 |
| NULLs in orders | 0 | 0 |
| Zero or negative order value | 0 | 0 |
| Orders before restaurant onboard date | 0 | 0 |
| Clicks > impressions, ad orders > clicks | 0 | 0 |

Fixes: orders moved to signup date + 30 to 60 days; spend capped with `LEAST(spend, daily_budget)`.

Cross-checks built into the script: the last running total equals the total delivered revenue (₹19,07,226.27), city and cuisine revenue both add up to the same total, one-time + repeat customers equal customers with orders (978), and the final row count of every table is printed.

---

## 🛠️ SQL Concepts Used

| Area | Used |
|---|---|
| Joins and aggregation | `INNER JOIN`, `GROUP BY`, `HAVING` |
| Subqueries and CTEs | chained CTEs, `IN` subqueries |
| Window functions | `LAG`, `RANK`, `SUM() OVER`, `AVG() OVER`, `FIRST_VALUE` |
| Functions | `ELT`, `MOD`, `FLOOR`, `RAND`, `LEAST`, `NULLIF`, `DATE_FORMAT`, `DATEDIFF` |
| Data changes | `INSERT ... SELECT`, `UPDATE ... JOIN` |
| Reusable objects | 2 views (`vw_campaign_kpis`, `vw_monthly_revenue`), 1 stored procedure (`sp_top_restaurants`) |

KPIs (CTR, CPC, ROAS) are always computed from totals, never by averaging per-row ratios.

---

## 📁 Repository Structure

```
food-ads-sql-analytics/
├── README.md
├── images/
│   ├── monthly_revenue.png
│   ├── revenue_by_city.png
│   └── loss_making_campaigns.png
└── scripts/
    ├── 01_setup_and_data.sql          # tables + synthetic data
    ├── 02_data_quality_checks.sql     # checks and fixes
    ├── 03_analysis_queries.sql        # business analysis
    └── 04_views_and_procedure.sql     # views + stored procedure
```

## ▶️ How to Run

1. Open any MySQL 8.0 editor (online editor or MySQL Workbench).
2. Run the four files in order, `01` to `04` (or the combined script once, top to bottom).
3. The script resets everything at the start. It uses `RAND()`, so every run creates new data and the numbers change.

---

## ⚠️ Known Limitations

- **Synthetic data:** city and cuisine differences are random, not real behaviour.
- **Restaurants:** `onboard_date` holds a single date, so a restaurant that left and rejoined is not modelled. Its older orders can look invalid.
- **Ad spend:** spend is capped at the daily budget, but clicks and ad revenue are not, which inflates ROAS (6 to 10 here, far above real campaigns).
- **Weak campaigns:** 5 campaigns are deliberately weakened (10% of their ad orders) to create loss-making cases. The ROAS ranking in Block 9 is from before this step.
- **Retention:** flat retention and a large January cohort come from random order generation, not real patterns.
- **Ads vs no ads:** the comparison is not causal, and `ad_orders` do not reconcile with the `orders` table.

---

## 🚀 What's Next

- Tableau Public dashboard built from the exported results (link will be added here).

---

## 👤 About Me

**Binoy Roy** · Data Analyst (SQL, Tableau, Excel)

[LinkedIn](https://www.linkedin.com/in/binoy-roy-885966280) · [GitHub](https://github.com/binoy-data-lab) · binoyroyofficial@gmail.com
