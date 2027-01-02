test_name: test_multi_join_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a join between 1 simple-metric input and 2 dimensions.
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, dim_listings_latest_rows AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    listing_id AS listing
    , country AS country_latest
  FROM ***************************.dim_listings_latest
)

, dim_listings_latest_rows_2 AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    listing_id AS listing
  FROM ***************************.dim_listings_latest
)

SELECT
  dim_listings_latest_rows.country_latest AS listing__country_latest
  , fct_bookings_rows.listing
  , fct_bookings_rows.__bookings
FROM fct_bookings_rows
LEFT OUTER JOIN dim_listings_latest_rows
  ON fct_bookings_rows.listing = dim_listings_latest_rows.listing
LEFT OUTER JOIN dim_listings_latest_rows_2
  ON fct_bookings_rows.listing = dim_listings_latest_rows_2.listing
