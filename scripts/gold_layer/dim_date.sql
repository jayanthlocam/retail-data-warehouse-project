/*
==================================================
Create Gold View: dim_date
==================================================
Purpose:
    Provide one row per day for Power BI date filters and sales trends.

    Our historical order, shipping and due dates fall within 2010-2014.
    Include full years, including days with no sales.
    Extend this range if we add source data outside these years.
==================================================
*/

CREATE OR REPLACE VIEW gold.dim_date AS

SELECT
    calendar_date::DATE AS date,
    EXTRACT(YEAR FROM calendar_date)::INT AS year,
    EXTRACT(QUARTER FROM calendar_date)::INT AS quarter,
    EXTRACT(MONTH FROM calendar_date)::INT AS month_number,
    TO_CHAR(calendar_date, 'FMMonth') AS month_name,
    EXTRACT(DAY FROM calendar_date)::INT AS day_of_month

-- generate_series creates one date at a time, increasing by one day.
FROM generate_series(
    TIMESTAMP '2010-01-01',
    TIMESTAMP '2014-12-31',
    INTERVAL '1 day'
) AS calendar(calendar_date);
