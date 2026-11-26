# SQL tests

Use `test_<layer>_<purpose>.sql` for test filenames.

After loading the data, open the matching file in your SQL editor:

1. Bronze: `bronze/test_bronze_load_integrity.sql`
2. Silver: `silver/test_silver_data_quality.sql`
3. Gold: `gold/test_gold_data_quality.sql`

Run one query at a time and read its comment for the expected result.
These queries only read data; they do not fix or reload anything.

Bronze counts are based on our current six CSV files. Raw data can contain
quality problems; Silver is where we check the cleaned data.

For Silver checks 1-8, no returned rows means no problems found by that check.
Check 9 compares sales counts. Check 10 shows missing dates for review.
Equal Bronze/Silver sales amounts are not required because Silver corrects amounts.

For Gold, checks 1-4 should return no rows, check 5 should show PASS, and
check 6 reports historical product matches and missing history.

These are starter checks. More checks can be added as we learn and find issues.

After creating `gold.dim_date` and updating `gold.fact_sales`, run
`gold/test_gold_reporting.sql` to check calendar coverage and product match labels.
