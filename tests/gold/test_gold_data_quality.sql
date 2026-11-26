/*
Gold layer validation (PostgreSQL): test_gold_data_quality.sql

Run after loading Silver and creating all Gold views, against the same data.
This script is read-only. A repeatable-read snapshot keeps all checks consistent.
Checks 1-4 should return zero rows; check 5 should report PASS for every metric.
Check 6 is diagnostic: missing historical coverage requires review, not deletion.
*/
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- 1. A customer must appear once in the dimension to avoid multiplying sales.
SELECT customer_id, COUNT(*) AS dimension_rows
FROM gold.dim_customer
GROUP BY customer_id
HAVING customer_id IS NULL OR COUNT(*) > 1;

-- 2. Every product version needs a number and a valid inclusive date range.
SELECT product_key, product_number, start_date, end_date
FROM gold.dim_products
WHERE product_number IS NULL
   OR BTRIM(product_number) = ''
   OR start_date IS NULL
   OR end_date < start_date;

-- 3. Two versions of the same product must never cover the same date.
-- NULL ends are open-ended; touching inclusive boundaries also overlap.
SELECT
    a.product_number,
    a.product_key AS first_version_key,
    b.product_key AS second_version_key,
    a.start_date AS first_start,
    a.end_date AS first_end,
    b.start_date AS second_start,
    b.end_date AS second_end
FROM gold.dim_products AS a
JOIN gold.dim_products AS b
    ON a.product_number = b.product_number
   AND a.product_key < b.product_key
   AND a.start_date <= COALESCE(b.end_date, 'infinity'::DATE)
   AND b.start_date <= COALESCE(a.end_date, 'infinity'::DATE);

-- 4. Verify the assumed source grain before testing it in the fact view.
-- Multiple unmatched products on one order can share a NULL product_key,
-- so (order_number, product_key) alone is not a reliable duplicate check.
SELECT sls_ord_num, sls_prd_key, COUNT(*) AS source_rows
FROM silver.crm_sales_details
GROUP BY sls_ord_num, sls_prd_key
HAVING COUNT(*) > 1;

-- 5. LEFT JOINs should preserve row count, amounts, quantities and NULL counts.
-- Reconcile against Silver because Silver intentionally transforms raw amounts.
WITH silver_metrics AS (
    SELECT
        COUNT(*) AS row_count,
        SUM(sls_sales::NUMERIC) AS sales_amount,
        SUM(sls_quantity::NUMERIC) AS quantity,
        COUNT(*) FILTER (WHERE sls_sales IS NULL) AS null_sales_rows,
        COUNT(*) FILTER (WHERE sls_quantity IS NULL) AS null_quantity_rows
    FROM silver.crm_sales_details
), gold_metrics AS (
    SELECT
        COUNT(*) AS row_count,
        SUM(sales_amount::NUMERIC) AS sales_amount,
        SUM(quantity::NUMERIC) AS quantity,
        COUNT(*) FILTER (WHERE sales_amount IS NULL) AS null_sales_rows,
        COUNT(*) FILTER (WHERE quantity IS NULL) AS null_quantity_rows
    FROM gold.fact_sales
)
SELECT
    metric.name AS metric,
    metric.silver_value,
    metric.gold_value,
    CASE WHEN metric.silver_value IS NOT DISTINCT FROM metric.gold_value
         THEN 'PASS' ELSE 'FAIL' END AS result
FROM silver_metrics AS s
CROSS JOIN gold_metrics AS g
CROSS JOIN LATERAL (VALUES
    ('row_count', s.row_count::NUMERIC, g.row_count::NUMERIC),
    ('sales_amount', s.sales_amount, g.sales_amount),
    ('quantity', s.quantity, g.quantity),
    ('null_sales_rows', s.null_sales_rows::NUMERIC, g.null_sales_rows::NUMERIC),
    ('null_quantity_rows', s.null_quantity_rows::NUMERIC, g.null_quantity_rows::NUMERIC)
) AS metric(name, silver_value, gold_value);

-- 6. Diagnose product matching without multiplying source sales rows.
-- Missing dates cannot establish which historical version applied.
WITH product_coverage AS (
    SELECT product_number, MIN(start_date) AS first_start_date
    FROM gold.dim_products
    GROUP BY product_number
), classified_sales AS (
    SELECT
        sd.sls_sales,
        CASE
            WHEN sd.sls_order_dt IS NULL THEN 'missing_order_date'
            WHEN pc.product_number IS NULL THEN 'unknown_product_number'
            WHEN matches.version_count > 1 THEN 'multiple_matching_versions'
            WHEN matches.version_count = 1 THEN 'matched'
            WHEN sd.sls_order_dt < pc.first_start_date THEN 'before_available_history'
            ELSE 'gap_or_missing_product_dates'
        END AS product_match_status
    FROM silver.crm_sales_details AS sd
    LEFT JOIN product_coverage AS pc
        ON sd.sls_prd_key = pc.product_number
    CROSS JOIN LATERAL (
        SELECT COUNT(*) AS version_count
        FROM gold.dim_products AS dp
        WHERE sd.sls_prd_key = dp.product_number
          AND sd.sls_order_dt >= dp.start_date
          AND (sd.sls_order_dt <= dp.end_date OR dp.end_date IS NULL)
    ) AS matches
)
SELECT
    product_match_status,
    COUNT(*) AS sales_rows,
    SUM(sls_sales::NUMERIC) AS sales_amount
FROM classified_sales
GROUP BY product_match_status
ORDER BY product_match_status;

COMMIT;
