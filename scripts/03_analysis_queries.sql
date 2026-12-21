-- =====================================================
-- PROJECT: Food Delivery & Ad Campaign Analytics
-- Database: MySQL 8.0 | Data: synthetic, generated with SQL
-- Author: Binoy Roy
-- Part 3 of 4 (03_analysis_queries.sql). Run files 01 to 04 in order.
-- RAND() creates new data on every run, so numbers change each time.
-- =====================================================


-- =====================================================
-- BLOCK 5: BASIC ANALYSIS
-- Goal: answer basic business questions from the orders data
-- Q1: total orders, total revenue (Delivered only), cancellation rate
-- Q2: orders and revenue per city
-- Q3: revenue per cuisine
-- Q4: top 5 restaurants by revenue
-- =====================================================

-- Q1: total orders, total revenue (Delivered only) and cancellation rate
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS total_revenue,
    CONCAT(ROUND(SUM(order_status = 'Cancelled') / COUNT(*) * 100, 2), '%') AS cancellation_rate
FROM orders;

-- Q2: delivered orders and revenue per city, highest revenue first
SELECT
    c.city,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END) AS total_orders,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
FROM orders o
JOIN customers c
    ON c.customer_id = o.customer_id
GROUP BY c.city
ORDER BY total_revenue DESC;

-- Q3a: delivered orders and revenue per cuisine, highest revenue first
SELECT
    r.cuisine,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END) AS total_orders,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
FROM orders o
JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
GROUP BY r.cuisine
ORDER BY total_revenue DESC;

-- Q3b: number of restaurants per cuisine (explains why Mughlai and Chinese lead in Q3a)
SELECT
    cuisine,
    COUNT(restaurant_id) AS total_restaurants
FROM restaurants
GROUP BY cuisine;

-- Q4: top 5 restaurants by delivered revenue
SELECT
    r.restaurant_name,
    r.city,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END) AS total_orders,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
FROM orders o
JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.restaurant_name, r.city
ORDER BY total_revenue DESC
LIMIT 5;


-- =====================================================
-- BLOCK 6: MONTH-OVER-MONTH REVENUE GROWTH
-- Step 1: delivered revenue per month
-- Step 2: wrap it in a CTE
-- Step 3: add last month's revenue using LAG
-- Step 4: calculate growth percentage
-- =====================================================

-- Block 6, Step 1: delivered revenue per month
SELECT
    DATE_FORMAT(order_date, '%Y-%m') AS order_month,
    SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS monthly_revenue
FROM orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY DATE_FORMAT(order_date, '%Y-%m');

-- Block 6, Step 2: wrap monthly revenue in a CTE
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS order_month,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS monthly_revenue
    FROM orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT *
FROM monthly_sales
ORDER BY order_month;

-- Block 6, Step 3: add last month's revenue using LAG
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS order_month,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS monthly_revenue
    FROM orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT
    *,
    LAG(monthly_revenue, 1) OVER (ORDER BY order_month) AS prev_month_revenue
FROM monthly_sales
ORDER BY order_month;

-- Block 6, Step 4: month-over-month growth percentage
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS order_month,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS monthly_revenue
    FROM orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
),
with_prev AS (
    SELECT
        *,
        LAG(monthly_revenue, 1) OVER (ORDER BY order_month) AS prev_month_revenue
    FROM monthly_sales
)
SELECT
    order_month,
    monthly_revenue,
    ROUND((monthly_revenue - prev_month_revenue) / prev_month_revenue * 100, 2) AS growth_pct
FROM with_prev
ORDER BY order_month;


-- =====================================================
-- BLOCK 7: TOP 3 RESTAURANTS PER CITY
-- Step 1: delivered revenue per restaurant (with its city)
-- Step 2: rank restaurants inside each city using RANK
-- Step 3: keep only rank 1 to 3
-- =====================================================

-- Block 7, Step 1: delivered revenue per restaurant with its city
WITH restaurant_sales AS (
    SELECT
        r.restaurant_id,
        r.restaurant_name,
        r.city,
        SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
    FROM orders o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    GROUP BY r.restaurant_id, r.restaurant_name, r.city
)
SELECT *
FROM restaurant_sales;

-- Block 7, Step 2: rank restaurants inside each city by delivered revenue
WITH restaurant_sales AS (
    SELECT
        r.restaurant_id,
        r.restaurant_name,
        r.city,
        SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
    FROM orders o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    GROUP BY r.restaurant_id, r.restaurant_name, r.city
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY city ORDER BY total_revenue DESC) AS rank_in_city
    FROM restaurant_sales
)
SELECT *
FROM ranked
ORDER BY city, rank_in_city;

-- Block 7, Step 3: top 3 restaurants per city by delivered revenue
WITH restaurant_sales AS (
    SELECT
        r.restaurant_id,
        r.restaurant_name,
        r.city,
        SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
    FROM orders o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    GROUP BY r.restaurant_id, r.restaurant_name, r.city
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY city ORDER BY total_revenue DESC) AS rank_in_city
    FROM restaurant_sales
)
SELECT *
FROM ranked
WHERE rank_in_city <= 3
ORDER BY city, rank_in_city;


-- =====================================================
-- BLOCK 8: RUNNING TOTAL AND MOVING AVERAGE
-- Step 1: delivered revenue per day
-- Step 2: running total (cumulative revenue) using SUM OVER
-- Step 3: 7-day moving average using AVG OVER
-- Steps 1 to 3 show only the first 10 days (LIMIT 10); the full calculation still runs.
-- =====================================================

-- Block 8, Step 1: delivered revenue per day (first 10 days only; LIMIT keeps the output short, 365 rows would be too long)
WITH daily_sales AS (
    SELECT
        order_date,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS daily_revenue
    FROM orders
    GROUP BY order_date
)
SELECT *
FROM daily_sales
ORDER BY order_date
LIMIT 10;

-- Block 8, Step 2: running total of delivered revenue
WITH daily_sales AS (
    SELECT
        order_date,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS daily_revenue
    FROM orders
    GROUP BY order_date
)
SELECT
    order_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY order_date) AS running_total
FROM daily_sales
ORDER BY order_date
LIMIT 10;

-- Block 8, Step 3: 7-day moving average of delivered revenue
WITH daily_sales AS (
    SELECT
        order_date,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS daily_revenue
    FROM orders
    GROUP BY order_date
)
SELECT
    order_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY order_date) AS running_total,
    ROUND(AVG(daily_revenue) OVER (ORDER BY order_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS moving_avg_7d
FROM daily_sales
ORDER BY order_date
LIMIT 10;

-- Check: last 3 days; the last running_total must equal the Q1 total_revenue
WITH daily_sales AS (
    SELECT
        order_date,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS daily_revenue
    FROM orders
    GROUP BY order_date
)
SELECT
    order_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY order_date) AS running_total
FROM daily_sales
ORDER BY order_date DESC
LIMIT 3;


-- =====================================================
-- BLOCK 9: AD CAMPAIGN KPIs (CTR, CPC, ROAS)
-- Step 1: total impressions, clicks, spend, ad orders and
--         ad revenue per campaign
-- Step 2: calculate CTR, CPC and ROAS from those totals
-- Step 3: rank campaigns by ROAS
-- =====================================================

-- Block 9, Step 1: total impressions, clicks, spend, ad orders and ad revenue per campaign
SELECT
    campaign_id,
    SUM(impressions) AS total_impressions,
    SUM(clicks) AS total_clicks,
    SUM(spend) AS total_spend,
    SUM(ad_orders) AS total_ad_orders,
    SUM(ad_revenue) AS total_ad_revenue
FROM campaign_daily
GROUP BY campaign_id
ORDER BY campaign_id;

-- Block 9, Step 2: CTR, CPC and ROAS per campaign (calculated from totals)
WITH campaign_totals AS (
    SELECT
        campaign_id,
        SUM(impressions) AS total_impressions,
        SUM(clicks) AS total_clicks,
        SUM(spend) AS total_spend,
        SUM(ad_orders) AS total_ad_orders,
        SUM(ad_revenue) AS total_ad_revenue
    FROM campaign_daily
    GROUP BY campaign_id
)
SELECT
    campaign_id,
    ROUND((total_clicks / total_impressions) * 100, 2) AS ctr_pct,
    ROUND(total_spend / NULLIF(total_clicks, 0), 2) AS cpc,
    ROUND(total_ad_revenue / total_spend, 2) AS roas
FROM campaign_totals;

-- Block 9, Step 3: rank campaigns by ROAS
WITH campaign_totals AS (
    SELECT
        campaign_id,
        SUM(impressions) AS total_impressions,
        SUM(clicks) AS total_clicks,
        SUM(spend) AS total_spend,
        SUM(ad_orders) AS total_ad_orders,
        SUM(ad_revenue) AS total_ad_revenue
    FROM campaign_daily
    GROUP BY campaign_id
),
campaign_kpis AS (
    SELECT
        campaign_id,
        ROUND((total_clicks / total_impressions) * 100, 2) AS ctr_pct,
        ROUND(total_spend / NULLIF(total_clicks, 0), 2) AS cpc,
        ROUND(total_ad_revenue / total_spend, 2) AS roas
    FROM campaign_totals
)
SELECT
    *,
    RANK() OVER (ORDER BY roas DESC) AS roas_rank
FROM campaign_kpis
ORDER BY roas_rank;


-- =====================================================
-- BLOCK 10: LOSS-MAKING CAMPAIGNS
-- Step 1: make 5 campaigns weak on purpose (low conversion),
--         because the generated data has no loss-making campaign
-- Step 2: find campaigns where spend is more than ad revenue
-- Step 3: add restaurant name, city and loss amount
-- =====================================================

-- Block 10, Step 1: weaken 5 campaigns on purpose (10% of the original ad orders)
UPDATE campaign_daily
SET ad_orders = FLOOR(ad_orders * 0.1)
WHERE campaign_id IN (1, 3, 7, 9, 13);

UPDATE campaign_daily
SET ad_revenue = ROUND(ad_orders * (RAND() * 650 + 150), 2)
WHERE campaign_id IN (1, 3, 7, 9, 13);

-- Check: the 5 weakened campaigns (1, 3, 7, 9, 13) should now have revenue below spend
SELECT campaign_id, SUM(spend) AS total_spend, SUM(ad_revenue) AS total_ad_revenue
FROM campaign_daily
WHERE campaign_id IN (1, 3, 7, 9, 13)
GROUP BY campaign_id;

-- Block 10, Steps 2 and 3: loss-making campaigns with restaurant name, city and loss amount
SELECT
    cg.campaign_id,
    r.restaurant_name,
    r.city,
    ROUND(SUM(cd.spend) - SUM(cd.ad_revenue), 2) AS loss_amount,
    SUM(cd.spend) AS total_spend,
    SUM(cd.ad_revenue) AS total_ad_revenue
FROM campaign_daily cd
JOIN campaigns cg
    ON cg.campaign_id = cd.campaign_id
JOIN restaurants r
    ON r.restaurant_id = cg.restaurant_id
GROUP BY cg.campaign_id, r.restaurant_name, r.city
HAVING SUM(cd.ad_revenue) < SUM(cd.spend)
ORDER BY loss_amount DESC;


-- =====================================================
-- BLOCK 11: REPEAT CUSTOMERS AND RETENTION COHORT
-- Step 1: delivered orders per customer
-- Step 2: repeat vs one-time customers
-- Step 3: first order month (cohort) of each customer
-- Step 4: retention: how many customers of each cohort
--         ordered again in the following months
-- =====================================================

-- Block 11, Step 1: delivered orders per customer (top 10)
SELECT
    customer_id,
    COUNT(*) AS total_orders
FROM orders
WHERE order_status = 'Delivered'
GROUP BY customer_id
ORDER BY total_orders DESC
LIMIT 10;

-- Block 11, Step 2: one-time vs repeat customers (delivered orders only)
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    CASE WHEN total_orders = 1 THEN 'One-Time' ELSE 'Repeat' END AS customer_type,
    COUNT(*) AS total_customers
FROM customer_orders
GROUP BY customer_type;

-- Block 11, Step 2 check: customers with at least one delivered order
-- Must equal One-Time + Repeat customers from the query above
SELECT COUNT(DISTINCT customer_id) AS customers_with_orders
FROM orders
WHERE order_status = 'Delivered';

-- Block 11, Step 3: cohort size (customers by month of first delivered order)
WITH first_orders AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_order_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    MONTH(first_order_date) AS cohort_month,
    COUNT(*) AS cohort_size
FROM first_orders
GROUP BY cohort_month
ORDER BY cohort_month;

-- Block 11, Step 4: retention percentage per cohort and month number
WITH first_orders AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_order_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
cohort_activity AS (
    SELECT
        MONTH(fo.first_order_date) AS cohort_month,
        MONTH(o.order_date) - MONTH(fo.first_order_date) AS month_number,
        COUNT(DISTINCT o.customer_id) AS active_customers
    FROM first_orders fo
    JOIN orders o
        ON o.customer_id = fo.customer_id
    WHERE o.order_status = 'Delivered'
    GROUP BY cohort_month, month_number
)
SELECT
    cohort_month,
    month_number,
    active_customers,
    ROUND(active_customers / FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_month ORDER BY month_number) * 100, 2) AS retention_pct
FROM cohort_activity
ORDER BY cohort_month, month_number;

-- Block 11 check: month 0 active customers must equal cohort size for every cohort
-- Expected: mismatched_cohorts = 0
WITH first_orders AS (
    SELECT customer_id, MIN(order_date) AS first_order_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
cohort_sizes AS (
    SELECT MONTH(first_order_date) AS cohort_month, COUNT(*) AS cohort_size
    FROM first_orders
    GROUP BY MONTH(first_order_date)
),
month_zero AS (
    SELECT
        MONTH(fo.first_order_date) AS cohort_month,
        COUNT(DISTINCT o.customer_id) AS active_customers
    FROM first_orders fo
    JOIN orders o ON o.customer_id = fo.customer_id
    WHERE o.order_status = 'Delivered'
      AND MONTH(o.order_date) = MONTH(fo.first_order_date)
    GROUP BY MONTH(fo.first_order_date)
)
SELECT COUNT(*) AS mismatched_cohorts
FROM cohort_sizes cs
JOIN month_zero mz ON mz.cohort_month = cs.cohort_month
WHERE cs.cohort_size <> mz.active_customers;


-- =====================================================
-- BLOCK 12: RESTAURANTS WITH ADS VS WITHOUT ADS
-- Step 1: how many restaurants ran at least one campaign
-- Step 2: label every restaurant as 'With Ads' or 'Without Ads'
-- Step 3: compare average delivered orders and revenue per restaurant
-- =====================================================

-- Block 12, Step 1: number of restaurants that ran at least one campaign
SELECT COUNT(DISTINCT restaurant_id) AS restaurants_with_ads
FROM campaigns;

-- Block 12, Step 2: label each restaurant as 'With Ads' or 'Without Ads'
-- Expected: 50 rows
SELECT
    restaurant_id,
    restaurant_name,
    CASE WHEN restaurant_id IN (SELECT restaurant_id FROM campaigns)
         THEN 'With Ads' ELSE 'Without Ads' END AS ads_status
FROM restaurants
ORDER BY restaurant_id;

-- Block 12, Step 3: average orders and revenue per restaurant, with ads vs without ads
-- Expected: 2 rows, and the restaurants column adds up to 50
WITH restaurant_sales AS (
    SELECT
        restaurant_id,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS total_orders,
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END * order_value) AS total_revenue
    FROM orders
    GROUP BY restaurant_id
),
restaurant_ads AS (
    SELECT
        restaurant_id,
        restaurant_name,
        CASE WHEN restaurant_id IN (SELECT restaurant_id FROM campaigns)
             THEN 'With Ads' ELSE 'Without Ads' END AS ads_status
    FROM restaurants
)
SELECT
    ra.ads_status,
    COUNT(*) AS restaurants,
    ROUND(AVG(rs.total_orders), 1) AS avg_orders,
    ROUND(AVG(rs.total_revenue), 2) AS avg_revenue
FROM restaurant_ads ra
JOIN restaurant_sales rs
    ON ra.restaurant_id = rs.restaurant_id
GROUP BY ra.ads_status
ORDER BY ra.ads_status;
