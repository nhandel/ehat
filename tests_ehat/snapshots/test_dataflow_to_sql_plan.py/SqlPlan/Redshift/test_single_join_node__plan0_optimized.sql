test_name: test_single_join_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a join between 1 simple-metric input and 1 dimension.
sql_engine: Redshift
---
SELECT
  fct_bookings_rows.listing
  , fct_bookings_rows.__bookings
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
) fct_bookings_rows
LEFT OUTER JOIN ***************************.dim_listings_latest
  ON fct_bookings_rows.listing = dim_listings_latest.listing_id
