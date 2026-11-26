
/*
==================================================
Create Gold View: fact_sales
==================================================
Purpose:
    Create a sales fact view by integrating sales
    transactions with customer and product dimensions.

Sources:
    silver.crm_sales_details
    gold.dim_products
    gold.dim_customer

Grain:
    One row per sales order-product line.
==================================================
*/


CREATE OR REPLACE VIEW gold.fact_sales AS

SELECT
    sd.sls_ord_num AS order_number,
    dp.product_key,
    dc.customer_key,
    sd.sls_order_dt AS order_date,
    sd.sls_ship_dt AS shipping_date,
    sd.sls_due_dt AS due_date,
    sd.sls_sales AS sales_amount,
    sd.sls_quantity AS quantity,
    sd.sls_price AS price,

    -- Keep the source product number even when no historical version matches.
    sd.sls_prd_key AS product_number,

    -- Explain missing product keys instead of hiding these sales in reports.
    CASE
        WHEN sd.sls_order_dt IS NULL THEN 'Missing order date'
        WHEN dp.product_key IS NULL THEN 'No matching historical version'
        ELSE 'Matched'
    END AS product_match_status

FROM silver.crm_sales_details AS sd

LEFT JOIN gold.dim_products AS dp
    ON sd.sls_prd_key = dp.product_number
   AND sd.sls_order_dt >= dp.start_date
   AND (
       sd.sls_order_dt <= dp.end_date
       OR dp.end_date IS NULL
   )

LEFT JOIN gold.dim_customer AS dc
    ON sd.sls_cust_id = dc.customer_id;
