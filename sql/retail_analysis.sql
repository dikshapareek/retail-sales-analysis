-- ============================================================
-- Retail Sales Analysis (SQLite)
-- Dataset: Online Retail, UK gift retailer, Dec 2010 to Dec 2011
-- Run order: 1 explore, 2 clean, 3 analyse, 4 retention
-- Prerequisite: Online_Retail.csv imported as table raw_sales
-- ============================================================

-- ===== 1. EXPLORE THE RAW DATA =====

-- 1.1 Total rows in the raw data (expected: 541,909)
SELECT COUNT(*) FROM raw_sales;

-- 1.2 Preview the first 10 rows
SELECT * FROM raw_sales LIMIT 10;

-- 1.3 Date range and number of countries (expected: 2010-12-01 to 2011-12-09, 38 countries)
SELECT MIN(InvoiceDate) AS first_date, MAX(InvoiceDate) AS last_date,
COUNT(DISTINCT Country) AS countries
FROM raw_sales;

-- 1.4 Rows with no CustomerID and no Description (expected: 135,080 and 1,454)
SELECT SUM(CustomerID IS NULL OR CustomerID = '') AS no_customer,
SUM(Description IS NULL OR Description = '') AS no_description
FROM raw_sales;

-- 1.5 Return lines, invoices starting with C (expected: 9,288)
SELECT COUNT(*) AS return_lines FROM raw_sales WHERE InvoiceNo LIKE 'C%';

-- 1.6 Rows with zero or negative price (expected: 2,517)
SELECT SUM(CAST(UnitPrice AS REAL) <= 0) AS zero_or_negative_price FROM
raw_sales;

-- ===== 2. CLEAN THE DATA =====

-- 2.0 Drop old tables so the file can be re-run
DROP TABLE IF EXISTS step2_products;
DROP TABLE IF EXISTS step1_dedup;
DROP TABLE IF EXISTS sales;

-- 2.1 Remove exact duplicates (expected: 536,641 rows)
CREATE TABLE step1_dedup AS
SELECT DISTINCT * FROM raw_sales;

-- 2.2 Remove non-product codes: postage, fees, manual adjustments (expected: 533,731 rows)
CREATE TABLE step2_products AS
SELECT * FROM step1_dedup
WHERE StockCode NOT IN ('POST','DOT','AMAZONFEE','M','D','CRUK','BANK CHARGES','S','B','PADS','C2','m');

-- 2.3 Build the final sales table with correct types, line_revenue, is_return and month; remove zero prices and pricing error 556444 (expected: 531,235 rows)
CREATE TABLE sales AS
SELECT CAST(InvoiceNo AS TEXT) AS InvoiceNo,
CAST(StockCode AS TEXT) AS StockCode,
TRIM(Description) AS Description,
CAST(Quantity AS INTEGER) AS Quantity,
InvoiceDate,
CAST(UnitPrice AS REAL) AS UnitPrice,
CASE WHEN CustomerID IS NULL OR CustomerID = '' THEN NULL
ELSE CAST(CustomerID AS INTEGER) END AS CustomerID,
Country,
CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL) AS line_revenue,
CASE WHEN InvoiceNo LIKE 'C%' THEN 1 ELSE 0 END AS is_return,
SUBSTR(InvoiceDate, 1, 7) AS month
FROM step2_products
WHERE CAST(UnitPrice AS REAL) > 0
AND InvoiceNo <> '556444';

-- 2.4 Reconcile row counts at every step (expected: 541,909 / 536,641 / 533,731 / 531,235)
SELECT 'raw' AS step, COUNT(*) AS row_count FROM raw_sales
UNION ALL SELECT 'after duplicates removed', COUNT(*) FROM step1_dedup
UNION ALL SELECT 'after non-products removed', COUNT(*) FROM step2_products
UNION ALL SELECT 'final sales table', COUNT(*) FROM sales;

-- ===== 3. ANALYSIS =====

-- 3.1 Gross sales, returns and net revenue (expected: 10,208,935.13 / -475,901.16 / 9,733,033.97)
SELECT ROUND(SUM(CASE WHEN is_return = 0 THEN line_revenue END), 2) AS
gross_sales,
ROUND(SUM(CASE WHEN is_return = 1 THEN line_revenue END), 2) AS
returns,
ROUND(SUM(line_revenue), 2) AS net_revenue
FROM sales;

-- 3.2 Sales invoices (expected: 19,772)
SELECT COUNT(DISTINCT InvoiceNo) AS sales_invoices FROM sales WHERE is_return
= 0;

-- 3.3 Identified customers (expected: 4,362)
SELECT COUNT(DISTINCT CustomerID) AS customers FROM sales;

-- 3.4 Average order value (expected: 516.33)
SELECT ROUND(SUM(CASE WHEN is_return = 0 THEN line_revenue END) /
COUNT(DISTINCT CASE WHEN is_return = 0 THEN InvoiceNo END), 2)
AS avg_order_value
FROM sales;

-- 3.5 Monthly net revenue and month-on-month change (expected: Nov 2011 net 1,427,125, MoM 34.4%)
WITH m AS (
SELECT month,
SUM(CASE WHEN is_return = 0 THEN line_revenue END) AS gross,
SUM(CASE WHEN is_return = 1 THEN line_revenue END) AS returns,
SUM(line_revenue) AS net,
COUNT(DISTINCT CASE WHEN is_return = 0 THEN InvoiceNo END) AS
invoices
FROM sales
GROUP BY month
)
SELECT month, ROUND(gross,0) AS gross, ROUND(returns,0) AS returns,
ROUND(net,0) AS net, invoices,
ROUND(100.0 * (net / LAG(net) OVER (ORDER BY month) - 1), 1) AS
mom_pct
FROM m
ORDER BY month;

-- 3.6 Top 10 products by net revenue (expected: 22423 Regency Cakestand, 164,459.49)
WITH top AS (
SELECT UPPER(StockCode) AS code, SUM(line_revenue) AS net_revenue
FROM sales
GROUP BY UPPER(StockCode)
ORDER BY net_revenue DESC
LIMIT 10
)
SELECT code,
(SELECT Description FROM sales
WHERE UPPER(StockCode) = top.code
GROUP BY Description ORDER BY COUNT(*) DESC LIMIT 1) AS product,
ROUND(net_revenue, 2) AS net_revenue
FROM top
ORDER BY net_revenue DESC;

-- 3.7 Net revenue and share by country (expected: UK 84.7%, Netherlands 2.9%)
SELECT Country,
ROUND(SUM(line_revenue), 2) AS net_revenue,
ROUND(100.0 * SUM(line_revenue) / (SELECT SUM(line_revenue) FROM
sales), 1) AS pct_share
FROM sales
GROUP BY Country
ORDER BY net_revenue DESC;

-- 3.8 Top 10 customers by net revenue with order counts (expected: 14646 = 278,778.02 and 72 orders)
SELECT CustomerID,
ROUND(SUM(line_revenue), 2) AS net_revenue,
COUNT(DISTINCT CASE WHEN is_return = 0 THEN InvoiceNo END) AS orders
FROM sales
WHERE CustomerID IS NOT NULL
GROUP BY CustomerID
ORDER BY net_revenue DESC
LIMIT 10;

-- 3.9 Customer concentration: top 10 and top 20 percent (expected: 16.7 and 73.9)
WITH cust AS (
SELECT CustomerID, SUM(line_revenue) AS net
FROM sales WHERE CustomerID IS NOT NULL GROUP BY CustomerID
),
ranked AS (
SELECT net, ROW_NUMBER() OVER (ORDER BY net DESC) AS rn, COUNT(*) OVER ()
AS n
FROM cust
)
SELECT ROUND(100.0 * SUM(CASE WHEN rn <= 10 THEN net END) / SUM(net), 1) AS
top10_pct,
ROUND(100.0 * SUM(CASE WHEN rn <= n * 0.2 THEN net END) / SUM(net), 1)
AS top20pct_pct
FROM ranked;

-- 3.10 Repeat customers (expected: 4,334 / 2,829 / 65.3)
WITH o AS (
SELECT CustomerID, COUNT(DISTINCT InvoiceNo) AS orders
FROM sales WHERE CustomerID IS NOT NULL AND is_return = 0
GROUP BY CustomerID
)
SELECT COUNT(*) AS customers,
SUM(orders >= 2) AS repeat_customers,
ROUND(100.0 * SUM(orders >= 2) / COUNT(*), 1) AS repeat_pct
FROM o;

-- 3.11 Return rate, reported vs adjusted for two cancelled bulk orders (expected: 4.7 and 2.3)
SELECT ROUND(100.0 * -SUM(CASE WHEN is_return = 1 THEN line_revenue END) /
SUM(CASE WHEN is_return = 0 THEN line_revenue END), 1) AS
reported_return_pct,
ROUND(100.0 * -SUM(CASE WHEN is_return = 1 AND InvoiceNo NOT IN
('C581484','C541433') THEN line_revenue END) /
SUM(CASE WHEN is_return = 0 AND InvoiceNo NOT IN
('581483','541431') THEN line_revenue END), 1) AS adjusted_return_pct
FROM sales;

-- 3.12 Share of revenue with no CustomerID (expected: 15.5)
SELECT ROUND(100.0 * SUM(CASE WHEN CustomerID IS NULL THEN line_revenue END)
/ SUM(line_revenue), 1) AS no_customer_id_pct
FROM sales;

-- ===== 4. COHORT RETENTION =====

-- 4.1 Average retention by months since first purchase (expected: month 1 = 20.4, month 3 = 23.3, month 6 = 24.4, month 12 = 26.5)
WITH first_purchase AS (
SELECT CustomerID, MIN(month) AS cohort
FROM sales
WHERE is_return = 0 AND CustomerID IS NOT NULL
GROUP BY CustomerID
),
act AS (
SELECT DISTINCT CustomerID, month
FROM sales
WHERE is_return = 0 AND CustomerID IS NOT NULL
),
c AS (
SELECT f.cohort,
(CAST(SUBSTR(a.month,1,4) AS INT) - CAST(SUBSTR(f.cohort,1,4) AS
INT)) * 12
+ CAST(SUBSTR(a.month,6,2) AS INT) - CAST(SUBSTR(f.cohort,6,2) AS
INT) AS months_since,
COUNT(DISTINCT a.CustomerID) AS customers
FROM first_purchase f
JOIN act a ON a.CustomerID = f.CustomerID
GROUP BY 1, 2
),
r AS (
  SELECT cohort, months_since, customers,
         100.0 * customers / FIRST_VALUE(customers) OVER (PARTITION BY cohort ORDER BY months_since) AS retention_pct
  FROM c
)
SELECT months_since, ROUND(AVG(retention_pct), 1) AS avg_retention
FROM r
GROUP BY months_since
ORDER BY months_since;

-- ===== 5. PRACTICE QUESTIONS =====

-- 5.1 Top 5 customers by number of orders (expected: 12748 with 206)
SELECT CustomerID,
       COUNT(DISTINCT InvoiceNo) AS orders
FROM sales
WHERE is_return = 0
  AND CustomerID IS NOT NULL
GROUP BY CustomerID
ORDER BY orders DESC
LIMIT 5;

-- 5.2 Months with the most sales invoices (expected: 2011-11 with 2,751)
SELECT month,
       COUNT(DISTINCT InvoiceNo) AS invoices
FROM sales
WHERE is_return = 0
GROUP BY month
ORDER BY invoices DESC
LIMIT 3;

-- 5.3 Customers with exactly one order (expected: 1,505)
WITH o AS (
  SELECT CustomerID,
         COUNT(DISTINCT InvoiceNo) AS orders
  FROM sales
  WHERE is_return = 0
    AND CustomerID IS NOT NULL
  GROUP BY CustomerID
)
SELECT COUNT(*) AS one_order_customers
FROM o
WHERE orders = 1;

-- 5.4 Customers and net revenue per customer by country (expected: UK has the most customers, 3,942)
SELECT Country,
       COUNT(DISTINCT CustomerID) AS customers,
       ROUND(SUM(line_revenue), 2) AS net_revenue,
       ROUND(SUM(line_revenue) / COUNT(DISTINCT CustomerID), 2) AS revenue_per_customer
FROM sales
WHERE CustomerID IS NOT NULL
GROUP BY Country
ORDER BY customers DESC;