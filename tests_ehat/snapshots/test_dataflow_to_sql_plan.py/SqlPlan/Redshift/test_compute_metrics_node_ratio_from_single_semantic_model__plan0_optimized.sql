test_name: test_compute_metrics_node_ratio_from_single_semantic_model
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests the compute metrics node for ratio type metrics sourced from a single semantic model.
sql_engine: Redshift
---
SELECT
  listing
  , listing__country_latest
  , CAST(bookings AS DOUBLE PRECISION) / CAST(NULLIF(bookers, 0) AS DOUBLE PRECISION) AS bookings_per_booker
FROM (
  SELECT
    fct_bookings.listing_id AS listing
    , dim_listings_latest.country AS listing__country_latest
  FROM ***************************.fct_bookings
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings.listing_id = dim_listings_latest.listing_id
  GROUP BY fct_bookings.listing_id, dim_listings_latest.country
) distinct_listing_and_country_latest
