-- =====================================================
-- PROJECT: Food Delivery & Ad Campaign Analytics
-- Database: MySQL 8.0 | Data: synthetic, generated with SQL
-- Author: Binoy Roy
-- Part 2 of 4 (02_data_quality_checks.sql). Run files 01 to 04 in order.
-- RAND() creates new data on every run, so numbers change each time.
-- =====================================================


-- =====================================================
-- BLOCK 4: DATA QUALITY CHECKS
-- Check 1: NULLs in orders (expected 0)
-- Check 2: zero or negative order_value (expected 0)
-- Check 3: orders before customer signup (found issue, fixed)
-- Check 4: orders before restaurant onboard date (expected 0)
-- Check 5: spend above daily budget (found issue, fixed)
-- =====================================================

-- Check 1: NULL count in every orders column, expected all 0
SELECT
    SUM(order_id IS NULL) AS null_oid,
    SUM(customer_id IS NULL) AS null_cid,
    SUM(restaurant_id IS NULL) AS null_rid,
    SUM(order_date IS NULL) AS null_order_date,
    SUM(order_status IS NULL) AS null_order_status,
    SUM(order_value IS NULL) AS null_order_value
FROM orders;

-- Check 2: orders with order_value zero or negative, expected 0
SELECT COUNT(*) AS bad_value_rows
FROM orders
WHERE order_value <= 0;

-- Check 3: orders placed before the customer's signup date
-- Expected 0 in real life; this synthetic data will show a non-zero count (known issue, fixed below)
SELECT COUNT(*) AS bad_orders
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_date < c.signup_date;

-- =====================================================
-- FIX: orders placed before customer signup
-- Found by the signup check above
-- Moves order_date to a random day after signup (still within 2024)
-- =====================================================
UPDATE orders o
JOIN customers c ON o.customer_id = c.customer_id
SET o.order_date = DATE_ADD(c.signup_date, INTERVAL FLOOR(RAND() * 31) + 30 DAY)
WHERE o.order_date < c.signup_date;

-- Check after fix: orders before signup, expected 0
SELECT COUNT(*) AS bad_orders_after_fix
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_date < c.signup_date;

-- Check 4: orders placed before the restaurant's onboard date, expected 0
SELECT COUNT(*) AS impossible_orders
FROM orders o
JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
WHERE o.order_date < r.onboard_date;

-- Check 5: days where spend is more than the campaign's daily budget
-- Expected 0 in real life; this synthetic data will show a non-zero count (known issue, fixed below)
SELECT COUNT(*) AS overspend_days
FROM campaigns cg
JOIN campaign_daily cd
    ON cd.campaign_id = cg.campaign_id
WHERE cg.daily_budget < cd.spend;

-- =====================================================
-- FIX: spend more than the campaign's daily budget
-- Caps spend at daily_budget using LEAST
-- =====================================================
UPDATE campaign_daily cd
JOIN campaigns cg
    ON cd.campaign_id = cg.campaign_id
SET cd.spend = LEAST(cd.spend, cg.daily_budget);

-- Check after fix: days where spend is more than daily budget, expected 0
SELECT COUNT(*) AS overspend_days_after_fix
FROM campaigns cg
JOIN campaign_daily cd ON cd.campaign_id = cg.campaign_id
WHERE cg.daily_budget < cd.spend;
