-- creating statgin_superstore table
CREATE TABLE staging_superstore (
    row_id INTEGER,
    order_id VARCHAR(50),
    order_date DATE,
    ship_date DATE,
    ship_mode VARCHAR(50),
    customer_id VARCHAR(50),
    customer_name VARCHAR(100),
    segment VARCHAR(50),
    country VARCHAR(100),
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code INTEGER,
    region VARCHAR(50),
    product_id VARCHAR(50),
    category VARCHAR(50),
    sub_category VARCHAR(50),
    product_name TEXT,
    sales NUMERIC(12,2),
    quantity INTEGER,
    discount NUMERIC(5,2),
    profit NUMERIC(12,2)
);

-- checking number of rows after importing external csv data file
SELECT COUNT(*)
FROM staging_superstore;

-- updating postal_code from integers to strings
ALTER TABLE staging_superstore
ALTER COLUMN postal_code TYPE VARCHAR(20);

-- verifying data columns and it's data types
SELECT
	column_name,
	data_type,
	character_maximum_length
FROM information_schema.columns
WHERE table_name = 'staging_superstore'
ORDER BY ordinal_position;

-- checking product id uniqueness
SELECT 
	product_id,
	COUNT(*) AS occurrences
FROM staging_superstore
GROUP BY product_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- checking product id uniquness
SELECT
	product_id,
	COUNT(DISTINCT product_name) AS names,
	COUNT(DISTINCT category) AS categories,
	COUNT(DISTINCT sub_Category) AS subcategories
FROM staging_superstore
GROUP BY product_id
HAVING
    COUNT(DISTINCT product_name) > 1
    OR COUNT(DISTINCT category) > 1
    OR COUNT(DISTINCT sub_category) > 1;

-- checking incosistent product names
SELECT
    product_id,
    STRING_AGG(DISTINCT product_name, ' | ') AS product_names
FROM staging_superstore
GROUP BY product_id
HAVING COUNT(DISTINCT product_name) > 1
ORDER BY product_id;

-- checking product uniqueness
SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT product_id) AS unique_product_ids,
    COUNT(DISTINCT (product_id, product_name)) AS unique_product_records
FROM staging_superstore;

-- creating dim_product table
CREATE TABLE dim_product (
    product_key SERIAL PRIMARY KEY,
    product_id VARCHAR(50),
    product_name TEXT,
    category VARCHAR(50),
    sub_category VARCHAR(50)
);

-- inserting data into dim_product
INSERT INTO dim_product (
    product_id,
    product_name,
    category,
    sub_category
)
SELECT DISTINCT
    product_id,
    product_name,
    category,
    sub_category
FROM staging_superstore;

-- verifying dim_product data
SELECT COUNT(*)
FROM dim_product;

-- verifying duplicate product ids
SELECT
    product_id,
    COUNT(*)
FROM dim_product
GROUP BY product_id
HAVING COUNT(*) > 1;

-- verifying customer_id uniqueness
SELECT
    customer_id,
    COUNT(DISTINCT customer_name) AS names,
    COUNT(DISTINCT segment) AS segments
FROM staging_superstore
GROUP BY customer_id
HAVING
    COUNT(DISTINCT customer_name) > 1
    OR COUNT(DISTINCT segment) > 1;

-- creating dim_customer table
CREATE TABLE dim_customer (
    customer_key SERIAL PRIMARY KEY,
    customer_id VARCHAR(50) UNIQUE,
    customer_name VARCHAR(100),
    segment VARCHAR(50)
);

-- insert data into dim_customer
INSERT INTO dim_customer (
    customer_id,
    customer_name,
    segment
)
SELECT DISTINCT
    customer_id,
    customer_name,
    segment
FROM staging_superstore;

-- verifying dim_customer data
SELECT COUNT(*)
FROM dim_customer;

-- verifying duplicate records
SELECT customer_id, COUNT(*)
FROM dim_customer
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- creating dim_date table
CREATE TABLE dim_date (
    date_key INTEGER PRIMARY KEY,
    full_date DATE UNIQUE,
    year INTEGER,
    quarter INTEGER,
    month INTEGER,
    month_name VARCHAR(20),
    day INTEGER,
    day_name VARCHAR(20)
);

-- insert data into dim_date
INSERT INTO dim_date (
    date_key,
    full_date,
    year,
    quarter,
    month,
    month_name,
    day,
    day_name
)
SELECT DISTINCT
    TO_CHAR(order_date, 'YYYYMMDD')::INTEGER,
    order_date,
    EXTRACT(YEAR FROM order_date)::INTEGER,
    EXTRACT(QUARTER FROM order_date)::INTEGER,
    EXTRACT(MONTH FROM order_date)::INTEGER,
    TO_CHAR(order_date, 'Month'),
    EXTRACT(DAY FROM order_date)::INTEGER,
    TO_CHAR(order_date, 'Day')
FROM staging_superstore
WHERE order_date IS NOT NULL;

-- verifying dim_date data
SELECT COUNT(*)
FROM dim_date;

-- checking earliest five dates
SELECT *
FROM dim_date
ORDER BY full_date
LIMIT 5;

-- checking sales transaction products records
SELECT COUNT(*)
FROM staging_superstore s
LEFT JOIN dim_product p
	ON s.product_id = p.product_id
	AND s.product_name = p.product_name
	AND s.category = p.category
	AND s.sub_category = p.sub_category
WHERE p.product_key IS NULL;

-- creating fact_sales table
CREATE TABLE fact_sales (
    sales_key SERIAL PRIMARY KEY,
    row_id INTEGER,
    order_id VARCHAR(50),
    order_date_key INTEGER REFERENCES dim_date(date_key),
    ship_date DATE,
    customer_key INTEGER REFERENCES dim_customer(customer_key),
    product_key INTEGER REFERENCES dim_product(product_key),
    sales NUMERIC(12,2),
    quantity INTEGER,
    discount NUMERIC(5,2),
    profit NUMERIC(12,2)
);

-- inserting data into fact_sales
INSERT INTO fact_sales (
    row_id,
    order_id,
    order_date_key,
    ship_date,
    customer_key,
    product_key,
    sales,
    quantity,
    discount,
    profit
)
SELECT
    s.row_id,
    s.order_id,
    TO_CHAR(s.order_date, 'YYYYMMDD')::INTEGER,
    s.ship_date,
    c.customer_key,
    p.product_key,
    s.sales,
    s.quantity,
    s.discount,
    s.profit
FROM staging_superstore s
JOIN dim_customer c
    ON s.customer_id = c.customer_id
JOIN dim_product p
    ON s.product_id = p.product_id
   AND s.product_name = p.product_name
   AND s.category = p.category
   AND s.sub_category = p.sub_category;

-- verifying fact_sales data
SELECT COUNT(*)
FROM fact_sales;

-- checking sales final summary
SELECT 
	SUM(sales) AS total_sales,
	SUM(profit) AS total_profit,
	SUM(quantity) AS total_quantity
FROM fact_sales;

-- checking if fact_sales and staging_superstore record matches
SELECT
    (SELECT COUNT(*) FROM staging_superstore) AS staging_count,
    (SELECT COUNT(*) FROM fact_sales) AS fact_sales_count;

-- checking fact_sales data profile
SELECT 
	COUNT(*) AS total_records,
	COUNT(DISTINCT order_id) AS unique_orders,
	COUNT(DISTINCT customer_key) AS unique_customers,
	COUNT(DISTINCT product_key) AS unique_products
FROM fact_sales;

-- Query 1 - checking overall business performance
SELECT 
	SUM(sales) AS total_sales,
	SUM(profit) AS total_profit,
	SUM(quantity) AS total_quantity,
	COUNT(DISTINCT order_id) AS total_orders,
	COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales;

-- Query 2: checking region-wise sales & profit
SELECT 
	region,
	SUM(sales) AS total_sales,
	SUM(profit) AS total_profit,
	COUNT(DISTINCT order_id) AS total_orders
FROM staging_superstore
GROUP BY region
ORDER BY total_sales DESC;

-- Query 3: checking category wise sales & profit
SELECT 
	p.category,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit,
	SUM(f.quantity) AS total_quantity
FROM fact_sales f
JOIN dim_product p
	ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY total_sales DESC;

-- Query 4: top 5 most profitable products
SELECT 
	p.product_name,
	p.category,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit
FROM fact_sales f
JOIN dim_product p
	ON f.product_key = p.product_key
GROUP BY p.product_name, p.category
ORDER BY total_profit DESC
LIMIT 5;

-- Query 5: bottom 5 least profitable products
SELECT
	p.product_name,
	p.category,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit
FROM fact_sales f
JOIN dim_product p
	ON f.product_key = p.product_key
GROUP BY p.product_name, p.category
ORDER BY total_profit ASC
LIMIT 5;

-- Query 6: checking monthly sales & profit trends
SELECT 
	d.year,
	d.month,
	TRIM(d.month_name) AS month_name,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit
FROM fact_sales f
JOIN dim_date d
	ON f.order_date_key = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

-- Query 7: checking top 5 customers by sales
SELECT 
	c.customer_name,
	c.segment,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit,
	COUNT(DISTINCT f.order_id) AS total_orders
FROM fact_sales f
JOIN dim_customer c
	ON f.customer_key = c.customer_key
GROUP BY c.customer_key, c.customer_name, c.segment
ORDER BY total_sales DESC
LIMIT 5;

-- Query 8: discount vs profit analysis
SELECT
	discount,
	COUNT(*) AS total_transactions,
	ROUND(SUM(sales), 2) AS total_sales,
	ROUND(SUM(profit), 2) AS total_profit,
	ROUND(AVG(profit), 2) AS avg_profit
FROM fact_sales
GROUP BY discount
ORDER BY discount;

-- checking average profit
SELECT
	discount,
	ROUND(SUM(profit), 2) AS total_profit,
	ROUND(AVG(profit), 2) AS avg_profit
FROM fact_sales
GROUP BY discount
ORDER BY discount;

-- Query 9: Ranking using windows function (CTE + Window function + Dense_RANK())
WITH product_profit AS(
	SELECT 
		p.product_name,
		p.category,
		SUM(f.profit) AS total_profit
	FROM fact_sales f
	JOIN dim_product p
		ON f.product_key = p.product_key
	GROUP BY p.product_name, p.category
),
ranked_products AS (
	SELECT 
		product_name,
		category,
		total_profit,
		DENSE_RANK() OVER(
			PARTITION BY category
			ORDER BY total_profit DESC
		) AS product_rank
	FROM product_profit
)
SELECT *
FROM ranked_products
WHERE product_rank <= 3
ORDER BY category, product_rank;

-- Query 10: CTE + subquery analysis
WITH region_profit AS (
	SELECT
		region,
		SUM(profit) AS total_profit
	FROM staging_superstore
	GROUP BY region
)
SELECT 
	region,
	ROUND(total_profit, 2) AS total_profit
FROM region_profit
WHERE total_profit > (
	SELECT AVG(total_profit)
	FROM region_profit
)
ORDER BY total_profit DESC;