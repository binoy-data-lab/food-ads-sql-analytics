-- =====================================================
-- PROJECT: Food Delivery & Ad Campaign Analytics
-- Database: MySQL 8.0 | Data: synthetic, generated with SQL
-- Author: Binoy Roy
-- Part 4 of 4 (04_views_and_procedure.sql). Run files 01 to 04 in order.
-- RAND() creates new data on every run, so numbers change each time.
-- =====================================================


-- =====================================================
-- BLOCK 13: VIEWS AND STORED PROCEDURE
-- Step 1: view of campaign KPIs (CTR, CPC, ROAS)
-- Step 2: view of monthly revenue and growth
-- Step 3: stored procedure that returns the top restaurants of a city
-- =====================================================

-- Block 13, Step 1: view of campaign KPIs
CREATE OR REPLACE VIEW vw_campaign_kpis AS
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
    campaign_id, ctr_pct, cpc, roas
FROM campaign_kpis;

-- Check: top 5 campaigns by ROAS from the view
-- Expected: 5 rows, roas in falling order, campaigns 1, 3, 7, 9, 13 not present (their ROAS is below 1)
SELECT * FROM vw_campaign_kpis ORDER BY roas DESC LIMIT 5;

-- Block 13, Step 2: view of monthly revenue and growth
CREATE OR REPLACE VIEW vw_monthly_revenue AS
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
    prev_month_revenue,
    ROUND((monthly_revenue - prev_month_revenue) / prev_month_revenue * 100, 2) AS growth_pct
FROM with_prev;

-- Check: monthly revenue and growth from the view
-- Expected: 12 rows, 4 columns, growth_pct is NULL for 2024-01 (no previous month)
SELECT * FROM vw_monthly_revenue ORDER BY order_month;

-- Block 13, Step 3a: top 3 restaurants of Mumbai (plain query, before making it a procedure)
SELECT
    r.restaurant_name,
    SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
FROM orders o
JOIN restaurants r
    ON r.restaurant_id = o.restaurant_id
WHERE r.city = 'Mumbai'
GROUP BY r.restaurant_id, r.restaurant_name
ORDER BY total_revenue DESC
LIMIT 3;

-- Block 13, Step 3: stored procedure for top restaurants of a city
DELIMITER //
CREATE PROCEDURE sp_top_restaurants(IN p_city VARCHAR(50), IN p_limit INT)
BEGIN
    SELECT
        r.restaurant_name,
        SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END * o.order_value) AS total_revenue
    FROM orders o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    WHERE r.city = p_city
    GROUP BY r.restaurant_id, r.restaurant_name
    ORDER BY total_revenue DESC
    LIMIT p_limit;
END //
DELIMITER ;

-- Check: Mumbai top 3 (all Mumbai restaurants, revenue falling) and Delhi top 5
CALL sp_top_restaurants('Mumbai', 3);
CALL sp_top_restaurants('Delhi', 5);


-- =====================================================
-- FINAL CHECK: row count of all tables
-- Run this after the full script to confirm every table is filled
-- Expected:
--   digits 10 | numbers 10000 | restaurants 50 | customers 1000
--   orders 5000 | campaigns 20 | campaign_daily 620 to 1220
-- =====================================================
SELECT 'digits' AS table_name, COUNT(*) AS total_rows FROM digits
UNION ALL
SELECT 'numbers', COUNT(*) FROM numbers
UNION ALL
SELECT 'restaurants', COUNT(*) FROM restaurants
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'campaigns', COUNT(*) FROM campaigns
UNION ALL
SELECT 'campaign_daily', COUNT(*) FROM campaign_daily;
