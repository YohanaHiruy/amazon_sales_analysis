/* =====================================================================
   AMAZON SALES ANALYSIS 2025 (MySQL)
   Author  : Yohana Hiruy
   Dataset : amazon_sales_data_2025.csv (250 orders, 2 Feb - 2 Apr 2025)
   Goal    : Find where the money is made, and where it leaks
   ===================================================================== */

CREATE DATABASE IF NOT EXISTS amazon_sales;
USE amazon_sales;

-- Check the import worked (expect 250)
SELECT COUNT(*) AS raw_rows FROM amazon_sales_raw;


/* ---------------------------------------------------------------------
   1. CLEANING
   - Date is stored as text in DD-MM-YY format, so i converted it to a real date
   - Trim stray spaces and set proper numeric types
   - Use clean snake_case column names (no spaces)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS sales_clean;

CREATE TABLE sales_clean AS
SELECT
    TRIM(`Order ID`)                     AS order_id,
    STR_TO_DATE(`Date`, '%d-%m-%y')      AS order_date,
    TRIM(Product)                        AS product,
    TRIM(Category)                       AS category,
    CAST(Price AS DECIMAL(10,2))         AS price,
    CAST(Quantity AS SIGNED)             AS quantity,
    CAST(`Total Sales` AS DECIMAL(10,2)) AS total_sales,
    TRIM(`Customer Name`)                AS customer_name,
    TRIM(`Customer Location`)            AS city,
    TRIM(`Payment Method`)               AS payment_method,
    TRIM(Status)                         AS status
FROM amazon_sales_raw;


/* ---------------------------------------------------------------------
   2. VALIDATE
   --------------------------------------------------------------------- */
SELECT COUNT(*)                                   AS total_rows,
       COUNT(*) - COUNT(DISTINCT order_id)        AS duplicate_orders,
       SUM(CASE WHEN price * quantity <> total_sales THEN 1 ELSE 0 END) AS bad_totals
FROM sales_clean;

SELECT MIN(order_date) AS first_order, MAX(order_date) AS last_order
FROM sales_clean;


/* ---------------------------------------------------------------------
   3. ANALYSIS: five business questions
   --------------------------------------------------------------------- */

/* Q1. How much of the booked money is really completed?
   Finding: Total booked sales are 243,845, but only 88,530 (36.3%) is
   Completed. Pending is 37.0% and Cancelled is 26.7%. */
SELECT status,
       COUNT(*)                                       AS orders,
       ROUND(SUM(total_sales), 0)                     AS sales,
       ROUND(SUM(total_sales) * 100.0
             / SUM(SUM(total_sales)) OVER (), 1)      AS pct_of_sales
FROM sales_clean
GROUP BY status
ORDER BY sales DESC;


/* Q2. Which categories drive sales?
   Finding: Electronics and Home Appliances make about 96% of all sales.
   Footwear, Clothing and Books together are under 4%. */
SELECT category,
       COUNT(*)                   AS orders,
       ROUND(SUM(total_sales), 0) AS sales,
       ROUND(AVG(total_sales), 0) AS avg_order
FROM sales_clean
GROUP BY category
ORDER BY sales DESC;


/* Q3. Which products make the most money?
   Finding: Refrigerator leads (78,000), then Laptop and Smartphone.
   Smartphone has the most orders (35) but ranks #3 for money
   because its price is lower. */
SELECT product,
       COUNT(*)                   AS orders,
       SUM(quantity)              AS units_sold,
       ROUND(SUM(total_sales), 0) AS sales
FROM sales_clean
GROUP BY product
ORDER BY sales DESC;


/* Q4. Where do cancellations hurt most?
   Finding: Home Appliances cancels 40% of orders versus 28-33% in the
   other categories, and it has the biggest ticket sizes. */
SELECT category,
       COUNT(*)                                               AS orders,
       SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END)  AS cancelled,
       ROUND(SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END)
             * 100.0 / COUNT(*), 1)                           AS cancel_pct
FROM sales_clean
GROUP BY category
ORDER BY cancel_pct DESC;


/* Q5. How do customers pay?
   Finding: PayPal leads with 28.6% of sales, then Credit Card (25.3%)
   and Gift Card (19.7%). Amazon Pay and Debit Card are each about 13%. */
SELECT payment_method,
       COUNT(*)                                   AS orders,
       ROUND(SUM(total_sales), 0)                 AS sales,
       ROUND(SUM(total_sales) * 100.0
             / SUM(SUM(total_sales)) OVER (), 1)  AS pct_of_sales
FROM sales_clean
GROUP BY payment_method
ORDER BY sales DESC;


/* ---------------------------------------------------------------------
   NOTES
   - Total Sales includes Pending and Cancelled orders, so "completed
     sales" is the honest revenue figure.
   - The data ends on 2 April, so April is a partial month.
   - Customers appear in many cities each, which suggests the data is
     synthetic. City-level conclusions are not reliable.
   ---------------------------------------------------------------------- */