test_name: test_compute_metrics_node_simple_expr
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests the compute metrics node for expr type metrics sourced from a single simple-metric input.
sql_engine: Redshift
---
SELECT
  listing
  , listing__country_latest
  , booking_value * 0.05 AS booking_fees
FROM (
  SELECT
    fct_bookings.listing_id AS listing
    , dim_listings_latest.country AS listing__country_latest
    , SUM(fct_bookings.booking_value) AS __booking_value
  FROM ***************************.fct_bookings
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings.listing_id = dim_listings_latest.listing_id
  GROUP BY fct_bookings.listing_id, dim_listings_latest.country
) booking_value_by_listing_and_country_latest
