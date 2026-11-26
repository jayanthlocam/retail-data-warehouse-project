# Naming Conventions

## General Rules

- Use lowercase snake_case: separate words with underscores.
- Use English names.
- Avoid SQL reserved words. Prefer descriptive names for new objects and columns.

## Bronze and Silver Tables

Pattern: `<source_system>_<entity>`

Start with the source system and preserve the source entity name and abbreviations.
Normalize uppercase source names to lowercase to follow the general rule.

| Source file | Bronze table | Silver table |
|---|---|---|
| CRM cust_info.csv | bronze.crm_cust_info | silver.crm_cust_info |
| CRM prd_info.csv | bronze.crm_prd_info | silver.crm_prd_info |
| CRM sales_details.csv | bronze.crm_sales_details | silver.crm_sales_details |
| ERP CUST_AZ12.csv | bronze.erp_cust_az12 | silver.erp_cust_az12 |
| ERP LOC_A101.csv | bronze.erp_loc_a101 | silver.erp_loc_a101 |
| ERP PX_CAT_G1V2.csv | bronze.erp_px_cat_g1v2 | silver.erp_px_cat_g1v2 |

## Gold Tables and Views

Pattern: `<category>_<entity>`

Use business names with `dim` for dimensions and `fact` for facts.

| Current view | Purpose |
|---|---|
| gold.dim_customer | Customer dimension |
| gold.dim_products | Historical product dimension |
| gold.dim_date | Calendar dimension |
| gold.fact_sales | Sales transactions |

## Surrogate Keys

Pattern: `<entity>_key`

Examples: `customer_key`, `product_key`.

The suffix applies to surrogate keys. A natural key, such as a calendar date,
does not need the suffix. Our Gold dimensions are views, so these key columns
do not have database-enforced primary key constraints.

## Technical Columns

Pattern: `dwh_<column_name>`

Reserve `dwh_` for warehouse-generated metadata.

Example: `dwh_create_date`, the timestamp when a Silver row was loaded.

## Loading Procedures

Pattern: `load_<layer>`

Examples: `bronze.load_bronze`, `silver.load_silver`.

## Test Files

Pattern: `tests/<layer>/test_<layer>_<purpose>.sql`

Examples:

- `tests/bronze/test_bronze_load_integrity.sql`
- `tests/silver/test_silver_data_quality.sql`
- `tests/gold/test_gold_data_quality.sql`
