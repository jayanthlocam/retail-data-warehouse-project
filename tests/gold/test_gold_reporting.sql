/*
Gold Reporting Checks
Run after creating dim_date and updating fact_sales.
These queries only read data. Run one query at a time.
*/

-- 1. Each calendar date should appear once. Expected: no rows.
SELECT date, COUNT(*) AS total_rows
FROM gold.dim_date
GROUP BY date
HAVING date IS NULL OR COUNT(*) > 1;

-- 2. Check calendar coverage and missing days.
-- Expected: 2010-01-01 through 2014-12-31, with total_days = expected_days.
SELECT MIN(date) AS first_date,
       MAX(date) AS last_date,
       COUNT(*) AS total_days,
       MAX(date) - MIN(date) + 1 AS expected_days
FROM gold.dim_date;

-- 3. All known order dates should exist in the calendar. Expected: no rows.
SELECT s.order_number, s.order_date
FROM gold.fact_sales AS s
LEFT JOIN gold.dim_date AS d ON s.order_date = d.date
WHERE s.order_date IS NOT NULL AND d.date IS NULL;

-- 4. A matched label should have a product key; other labels should not.
-- Expected: no rows.
SELECT order_number, product_number, product_key, product_match_status
FROM gold.fact_sales
WHERE product_match_status IS NULL
   OR product_match_status NOT IN (
       'Matched', 'Missing order date', 'No matching historical version'
   )
   OR (product_match_status = 'Matched' AND product_key IS NULL)
   OR (product_match_status <> 'Matched' AND product_key IS NOT NULL)
   OR (order_date IS NULL AND product_match_status <> 'Missing order date')
   OR (order_date IS NOT NULL AND product_match_status = 'Missing order date');

-- 5. Review product coverage. These groups should include every sale.
SELECT product_match_status,
       COUNT(*) AS sales_rows,
       SUM(sales_amount) AS total_sales
FROM gold.fact_sales
GROUP BY product_match_status
ORDER BY product_match_status;
