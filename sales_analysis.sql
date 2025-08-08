CREATE DATABASE e_commerce;

USE e_commerce;

SELECT * 
FROM sample_superstore;

CREATE TABLE superstore_copy 
SELECT * FROM sample_superstore;

SELECT * FROM superstore_copy;

DESCRIBE superstore_copy;

SELECT 
    SUM(CASE WHEN "Order ID" IS NULL THEN 1 ELSE 0 END) AS null_order_id,
    SUM(CASE WHEN "Order Date" IS NULL THEN 1 ELSE 0 END) AS null_order_date,
    SUM(CASE WHEN "Customer Name" IS NULL THEN 1 ELSE 0 END) AS null_customer_name,
    SUM(CASE WHEN Segment IS NULL THEN 1 ELSE 0 END) AS null_segment,
    SUM(CASE WHEN Region IS NULL THEN 1 ELSE 0 END) AS null_region,
    SUM(CASE WHEN Category IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN Sales IS NULL THEN 1 ELSE 0 END) AS null_sales,
    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END) AS null_profit
FROM superstore_copy;


WITH ranked_orders AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY `Order ID`, `Product Name`, Sales, Profit
               ORDER BY `Order Date`
           ) AS rn
    FROM superstore_copy
)
SELECT * FROM ranked_orders
WHERE rn > 1;

WITH ranked_orders AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY `Order ID`, `Product Name`, Sales, Profit
               ORDER BY `Order Date`
           ) AS rn
    FROM superstore_copy
)
DELETE FROM superstore_copy
WHERE `Order ID` IN (
    SELECT `Order ID`
    FROM ranked_orders
    WHERE rn > 1
);


ALTER TABLE superstore_copy ADD COLUMN `Profit Margin` DECIMAL(5,2);

UPDATE superstore_copy
SET `Profit Margin` = ROUND(Profit / Sales, 2);


SELECT 
    Region,
    ROUND(SUM(Sales), 2) AS Total_Sales,
    ROUND(SUM(Profit), 2) AS Total_Profit
FROM superstore_copy
GROUP BY Region
ORDER BY Total_Sales DESC;


SELECT 
    `Sub-Category`,
    ROUND(SUM(Profit), 2) AS Total_Profit
FROM superstore_copy
GROUP BY `Sub-Category`
ORDER BY Total_Profit DESC
LIMIT 5;


SELECT 
    Segment,
    ROUND(AVG(Sales), 2) AS Avg_Order_Value
FROM superstore_copy
GROUP BY Segment;

SELECT 
    `Customer Name`,
    ROUND(SUM(Profit), 2) AS Total_Profit
FROM superstore_copy
GROUP BY `Customer Name`
ORDER BY Total_Profit DESC
LIMIT 10;


SELECT 
    Category,
    ROUND(SUM(Profit) / SUM(Sales), 2) AS Profit_Margin
FROM superstore_copy
GROUP BY Category
ORDER BY Profit_Margin DESC;


SELECT 
    Category,
    `Product Name`,
    Sales,
    RANK() OVER (PARTITION BY Category ORDER BY Sales DESC) AS rank_in_category
FROM superstore_copy
ORDER BY Category, rank_in_category
LIMIT 100;

WITH monthly_orders AS (
    SELECT 
        `Customer ID`, 
        DATE_FORMAT(STR_TO_DATE(`Order Date`, '%m/%d/%Y'), '%Y-%m') AS order_month
    FROM superstore_copy
    GROUP BY `Customer ID`, order_month
),
retention_base AS (
    SELECT 
        a.`Customer ID`,
        a.order_month AS current_month,
        b.order_month AS next_month
    FROM monthly_orders a
    LEFT JOIN monthly_orders b
      ON a.`Customer ID` = b.`Customer ID`
     AND DATE_ADD(LAST_DAY(STR_TO_DATE(a.order_month, '%Y-%m')), INTERVAL 1 DAY) = STR_TO_DATE(CONCAT(b.order_month, '-01'), '%Y-%m-%d')
)
SELECT 
    current_month,
    COUNT(DISTINCT `Customer ID`) AS total_customers,
    COUNT(DISTINCT CASE WHEN next_month IS NOT NULL THEN `Customer ID` END) AS retained_next_month,
    ROUND(COUNT(DISTINCT CASE WHEN next_month IS NOT NULL THEN `Customer ID` END) / COUNT(DISTINCT `Customer ID`) * 100, 2) AS retention_rate
FROM retention_base
GROUP BY current_month
ORDER BY current_month;


WITH base AS (
    SELECT 
        `Order ID`, 
        MAX(Profit) AS total_profit,
        COUNT(*) AS item_count
    FROM superstore_copy
    GROUP BY `Order ID`
),
funnel AS (
    SELECT
        COUNT(DISTINCT `Order ID`) AS total_orders,
        COUNT(DISTINCT CASE WHEN total_profit > 0 THEN `Order ID` END) AS profitable_orders,
        COUNT(DISTINCT CASE WHEN total_profit <= 0 THEN `Order ID` END) AS returned_or_loss_orders
    FROM base
)
SELECT 
    total_orders,
    profitable_orders,
    ROUND(profitable_orders / total_orders * 100, 2) AS profit_conversion_rate,
    returned_or_loss_orders,
    ROUND(returned_or_loss_orders / total_orders * 100, 2) AS return_or_loss_rate
FROM funnel;





