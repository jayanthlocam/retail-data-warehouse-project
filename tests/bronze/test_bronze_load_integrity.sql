/*
Bronze Load Tests
Run after loading Bronze. Run each query separately in your SQL editor.
Compare the results with the expected counts from our supplied CSV files.
Bronze keeps raw data, so duplicates and missing values are not rejected here.
*/

-- 1. CRM customers: expected 18494 rows
SELECT COUNT(*) AS total_rows
FROM bronze.crm_cust_info;

-- 2. CRM products: expected 397 rows
SELECT COUNT(*) AS total_rows
FROM bronze.crm_prd_info;

-- 3. CRM sales: expected 60398 rows
SELECT COUNT(*) AS total_rows
FROM bronze.crm_sales_details;

-- 4. ERP customers: expected 18484 rows
SELECT COUNT(*) AS total_rows
FROM bronze.erp_cust_az12;

-- 5. ERP locations: expected 18484 rows
SELECT COUNT(*) AS total_rows
FROM bronze.erp_loc_a101;

-- 6. ERP categories: expected 37 rows
SELECT COUNT(*) AS total_rows
FROM bronze.erp_px_cat_g1v2;
