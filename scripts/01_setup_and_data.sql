-- =====================================================
-- PROJECT: Food Delivery & Ad Campaign Analytics
-- Database: MySQL 8.0 | Data: synthetic, generated with SQL
-- Author: Binoy Roy
-- Run the whole script once, top to bottom.
-- RAND() creates new data on every run, so numbers change each time.
-- =====================================================


-- #####################################################
-- FILE 1 of 4: 01_setup_and_data.sql
-- #####################################################

-- =====================================================
-- RESET: drop everything (views and procedure first, then tables,
-- dependent tables before the tables they depend on)
-- =====================================================
DROP VIEW IF EXISTS vw_campaign_kpis;
DROP VIEW IF EXISTS vw_monthly_revenue;
DROP PROCEDURE IF EXISTS sp_top_restaurants;

DROP TABLE IF EXISTS campaign_daily;
DROP TABLE IF EXISTS campaigns;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS restaurants;
DROP TABLE IF EXISTS numbers;
DROP TABLE IF EXISTS digits;


-- =====================================================
-- HELPER TABLES
-- digits: 0 to 9 | numbers: 1 to 10000
-- Used to generate bulk rows in the tables below
-- =====================================================
CREATE TABLE digits (
    d INT PRIMARY KEY
);

INSERT INTO digits VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);

CREATE TABLE numbers (
    num INT PRIMARY KEY
);

INSERT INTO numbers
SELECT a.d + b.d * 10 + c.d * 100 + e.d * 1000 + 1
FROM digits a, digits b, digits c, digits e;

-- Check: expected 1, 10000, 10000
SELECT MIN(num), MAX(num), COUNT(*) FROM numbers;


-- =====================================================
-- TABLE 1: restaurants (50 rows)
-- Step 1: create table
-- Step 2: insert id and name
-- Step 3: update city (rotating), cuisine (rotating),
--         rating (random 3-5), onboard_date (random 2023)
-- Step 4: check rows and NULLs
-- =====================================================
CREATE TABLE restaurants (
    restaurant_id   INT PRIMARY KEY,
    restaurant_name VARCHAR(100),
    city            VARCHAR(50),
    cuisine         VARCHAR(50),
    rating          DECIMAL(2,1),
    onboard_date    DATE
);

INSERT INTO restaurants (restaurant_id, restaurant_name)
SELECT num, CONCAT('Restaurant', ' ', num)
FROM numbers
WHERE num < 51;

UPDATE restaurants
SET city = ELT(MOD(restaurant_id, 5) + 1,
    'Delhi','Mumbai','Bengaluru','Hyderabad','Kolkata');

UPDATE restaurants
SET cuisine = ELT(MOD(restaurant_id, 6) + 1,
    'North Indian','Mughlai','Chinese','Turkish','South Indian','Japanese');

UPDATE restaurants
SET rating = ROUND(RAND() * 2 + 3, 1);

UPDATE restaurants
SET onboard_date = DATE_ADD('2023-01-01', INTERVAL FLOOR(RAND() * 365) DAY);

-- Check: first 5 rows, no NULLs
SELECT * FROM restaurants LIMIT 5;

-- Check: expected 50, 50
SELECT COUNT(*) AS total_rows,
       COUNT(city) AS city_filled
FROM restaurants;


-- =====================================================
-- TABLE 2: customers (1000 rows)
-- Step 1: create table
-- Step 2: insert customer_id (1 to 1000)
-- Step 3: update city (random of 5),
--         signup_date (random, 2023-01-01 to 2024-06-30)
-- Step 4: check rows and NULLs
-- =====================================================
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    city        VARCHAR(50),
    signup_date DATE
);

INSERT INTO customers (customer_id)
SELECT num
FROM numbers
WHERE num BETWEEN 1 AND 1000;

UPDATE customers
SET city = ELT(FLOOR(RAND() * 5) + 1,
    'Delhi','Mumbai','Bengaluru','Hyderabad','Kolkata');

UPDATE customers
SET signup_date = DATE_ADD('2023-01-01', INTERVAL FLOOR(RAND() * 547) DAY);

-- Check: expected 1000, 1000, 1000; dates between 2023-01-01 and 2024-06-30
SELECT COUNT(*) AS total_rows,
       COUNT(city) AS city_filled,
       COUNT(signup_date) AS date_filled,
       MIN(signup_date), MAX(signup_date)
FROM customers;

-- Check: 5 cities, about 200 each (not exactly equal, RAND is random)
SELECT city, COUNT(*) AS total
FROM customers
GROUP BY city;


-- =====================================================
-- TABLE 3: orders (5000 rows)
-- Step 1: create table
-- Step 2: insert order_id (1 to 5000)
-- Step 3: update customer_id, restaurant_id, order_date,
--         order_value, order_status
-- Step 4: check rows and NULLs
-- =====================================================
CREATE TABLE orders (
    order_id      INT PRIMARY KEY,
    customer_id   INT,
    restaurant_id INT,
    order_date    DATE,
    order_status  VARCHAR(50),
    order_value   DECIMAL(10,2),
    FOREIGN KEY (customer_id)   REFERENCES customers (customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES restaurants (restaurant_id)
);

INSERT INTO orders (order_id)
SELECT num
FROM numbers
WHERE num BETWEEN 1 AND 5000;

-- Check: expected 5000
SELECT COUNT(*) FROM orders;

UPDATE orders
SET customer_id = FLOOR(RAND() * (1000 - 1 + 1)) + 1;

UPDATE orders
SET restaurant_id = FLOOR(RAND() * (50 - 1 + 1)) + 1;

-- Check: customer_id 1 to 1000, restaurant_id 1 to 50
SELECT MIN(customer_id), MAX(customer_id),
       MIN(restaurant_id), MAX(restaurant_id)
FROM orders;

UPDATE orders
SET order_date = DATE_ADD('2024-01-01', INTERVAL FLOOR(RAND() * 366) DAY);

-- Check: dates between 2024-01-01 and 2024-12-31
SELECT MIN(order_date), MAX(order_date) FROM orders;

UPDATE orders
SET order_value = ROUND(RAND() * 650 + 150, 2);

UPDATE orders
SET order_status = CASE
    WHEN RAND() < 0.8 THEN 'Delivered'
    WHEN RAND() < 0.5 THEN 'Cancelled'
    ELSE 'Pending'
END;

-- Check: value between 150 and 800
SELECT MIN(order_value), MAX(order_value) FROM orders;

-- Check: Delivered about 4000, Cancelled about 500, Pending about 500
SELECT order_status, COUNT(*) AS total
FROM orders
GROUP BY order_status;


-- =====================================================
-- TABLE 4: campaigns (20 rows)
-- Step 1: create table
-- Step 2: insert campaign_id (1 to 20)
-- Step 3: update restaurant_id (random 1 to 50),
--         start_date (random, Jan to Oct 2024),
--         end_date (start_date + 30 to 60 days),
--         daily_budget (random, 500 to 5000)
-- Step 4: check rows, NULLs and campaign length
-- =====================================================
CREATE TABLE campaigns (
    campaign_id   INT PRIMARY KEY,
    restaurant_id INT,
    start_date    DATE,
    end_date      DATE,
    daily_budget  INT,
    FOREIGN KEY (restaurant_id) REFERENCES restaurants (restaurant_id)
);

INSERT INTO campaigns (campaign_id)
SELECT num
FROM numbers
WHERE num BETWEEN 1 AND 20;

UPDATE campaigns
SET restaurant_id = FLOOR(RAND() * (50 - 1 + 1)) + 1;

UPDATE campaigns
SET start_date = DATE_ADD('2024-01-01', INTERVAL FLOOR(RAND() * 305) DAY);

UPDATE campaigns
SET end_date = DATE_ADD(start_date, INTERVAL FLOOR(RAND() * 31) + 30 DAY);

UPDATE campaigns
SET daily_budget = FLOOR(RAND() * (5000 - 500 + 1)) + 500;

-- Check: 20 rows, no NULLs, every campaign runs 30 to 60 days
SELECT COUNT(*) AS total_rows,
       COUNT(end_date) AS end_filled,
       MIN(DATEDIFF(end_date, start_date)) AS min_days,
       MAX(DATEDIFF(end_date, start_date)) AS max_days
FROM campaigns;


-- =====================================================
-- TABLE 5: campaign_daily (about 900 rows)
-- One row per campaign per day (daily ad performance)
-- Step 1: create table (primary key = campaign_id + report_date)
-- Step 2: insert campaign_id and report_date
--         (JOIN campaigns with numbers, one row per campaign day)
-- Step 3: update impressions, clicks, spend, ad_orders, ad_revenue
--         (order matters: clicks needs impressions,
--          spend and ad_orders need clicks,
--          ad_revenue needs ad_orders)
-- Step 4: check rows, NULLs and logic
--         (clicks <= impressions, ad_orders <= clicks)
-- =====================================================
CREATE TABLE campaign_daily (
    campaign_id INT,
    report_date DATE,
    impressions INT,
    clicks      INT,
    spend       DECIMAL(10,2),
    ad_orders   INT,
    ad_revenue  DECIMAL(10,2),
    PRIMARY KEY (campaign_id, report_date),
    FOREIGN KEY (campaign_id) REFERENCES campaigns (campaign_id)
);

INSERT INTO campaign_daily (campaign_id, report_date)
SELECT
    c.campaign_id,
    DATE_ADD(c.start_date, INTERVAL n.num - 1 DAY)
FROM campaigns c
JOIN numbers n
    ON n.num <= DATEDIFF(c.end_date, c.start_date) + 1;

-- Check: about 900 rows (between 620 and 1220: 20 campaigns x 31 to 61 days)
SELECT COUNT(*) FROM campaign_daily;

-- Check: no report_date outside the campaign's start and end date, expected 0
SELECT COUNT(*) AS bad_rows
FROM campaign_daily d
JOIN campaigns c ON c.campaign_id = d.campaign_id
WHERE d.report_date < c.start_date OR d.report_date > c.end_date;

UPDATE campaign_daily
SET impressions = FLOOR(RAND() * (10000 - 1000 + 1)) + 1000;

UPDATE campaign_daily
SET clicks = FLOOR(impressions * (RAND() * 0.04 + 0.01));

-- Check: impressions 1000 to 10000, clicks about 10 to 500, bad_clicks = 0
SELECT MIN(impressions), MAX(impressions),
       MIN(clicks), MAX(clicks),
       SUM(clicks > impressions) AS bad_clicks
FROM campaign_daily;

UPDATE campaign_daily
SET spend = ROUND(clicks * (RAND() * 7 + 3), 2);

UPDATE campaign_daily
SET ad_orders = FLOOR(clicks * (RAND() * 0.1 + 0.05));

UPDATE campaign_daily
SET ad_revenue = ROUND(ad_orders * (RAND() * 650 + 150), 2);

-- Check: no NULLs, ad_orders never more than clicks (bad_orders = 0)
SELECT MIN(spend), MAX(spend),
       MIN(ad_orders), MAX(ad_orders),
       MIN(ad_revenue), MAX(ad_revenue),
       SUM(ad_orders > clicks) AS bad_orders
FROM campaign_daily;
