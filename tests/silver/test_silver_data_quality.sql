/*
Silver Data Quality Tests
Run after loading Silver. Run each query separately in your SQL editor.
Checks 1-8 should return no rows. Any returned rows need investigation.
Check 9 compares counts. Check 10 shows known missing dates for review.
*/

-- 1. Customer IDs should not be missing or repeated.
SELECT cst_id, COUNT(*) AS total_rows
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING cst_id IS NULL OR COUNT(*) > 1;

-- 2. Customer names should not contain leading/trailing spaces or empty strings.
-- NULL names are allowed when the source name is missing.
SELECT cst_id, cst_firstname, cst_lastname
FROM silver.crm_cust_info
WHERE cst_firstname <> TRIM(cst_firstname)
   OR cst_lastname <> TRIM(cst_lastname)
   OR cst_firstname = ''
   OR cst_lastname = '';

-- 3. Customer gender and marital status should use our standardized values.
SELECT cst_id, cst_gndr, cst_marital_status
FROM silver.crm_cust_info
WHERE cst_gndr IS NULL
   OR cst_gndr NOT IN ('Male', 'Female', 'n/a')
   OR cst_marital_status IS NULL
   OR cst_marital_status NOT IN ('Single', 'Married', 'n/a');

-- 4. Products should have nonnegative costs and valid historical dates.
-- A NULL end date is allowed for the latest version.
SELECT prd_id, prd_key, prd_cost, prd_start_dt, prd_end_dt
FROM silver.crm_prd_info
WHERE prd_cost IS NULL
   OR prd_cost < 0
   OR prd_start_dt IS NULL
   OR prd_end_dt < prd_start_dt;

-- 5. Two versions of the same product should not cover the same date.
-- a and b represent two rows from the same product table.
-- Comparing IDs avoids comparing a row to itself or showing a pair twice.
SELECT a.prd_key, a.prd_id AS first_version, b.prd_id AS second_version
FROM silver.crm_prd_info AS a
JOIN silver.crm_prd_info AS b
    ON a.prd_key = b.prd_key
   AND a.prd_id < b.prd_id
WHERE (a.prd_end_dt IS NULL OR b.prd_start_dt <= a.prd_end_dt)
  AND (b.prd_end_dt IS NULL OR a.prd_start_dt <= b.prd_end_dt);

-- 6. Sales values should be positive and sales = quantity * price.
-- NUMERIC avoids integer overflow during multiplication.
SELECT sls_ord_num, sls_sales, sls_quantity, sls_price
FROM silver.crm_sales_details
WHERE sls_sales IS NULL OR sls_sales <= 0
   OR sls_quantity IS NULL OR sls_quantity <= 0
   OR sls_price IS NULL OR sls_price <= 0
   OR sls_sales::NUMERIC <> sls_quantity::NUMERIC * sls_price::NUMERIC;

-- 7. A known order date should not be after its shipping or due date.
SELECT sls_ord_num, sls_order_dt, sls_ship_dt, sls_due_dt
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;

-- 8. Every sale should reference an existing customer.
-- LEFT JOIN keeps all sales; NULL on the customer side means no match.
SELECT s.sls_ord_num, s.sls_cust_id
FROM silver.crm_sales_details AS s
LEFT JOIN silver.crm_cust_info AS c
    ON s.sls_cust_id = c.cst_id
WHERE c.cst_id IS NULL;

-- 9. Sales row counts should match: Silver should not drop or add sales.
-- These two queries should return the same number.
SELECT COUNT(*) AS bronze_sales_rows
FROM bronze.crm_sales_details;

SELECT COUNT(*) AS silver_sales_rows
FROM silver.crm_sales_details;

-- 10. Review missing order dates. This may return rows from our source data.
-- We keep these sales rather than inventing an order date.
SELECT sls_ord_num, sls_order_dt, sls_ship_dt
FROM silver.crm_sales_details
WHERE sls_order_dt IS NULL;
