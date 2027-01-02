test_name: test_compute_metrics_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a leaf compute metrics node.
sql_engine: Redshift
---
SELECT
  fct_bookings_rows.listing
  , dim_listings_latest.country AS listing__country_latest
  , SUM(fct_bookings_rows.__bookings) AS bookings
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
) fct_bookings_rows
LEFT OUTER JOIN ***************************.dim_listings_latest
  ON fct_bookings_rows.listing = dim_listings_latest.listing_id
GROUP BY fct_bookings_rows.listing, dim_listings_latest.country
