test_name: test_scd_group_by_and_coarser_grain
test_filename: test_query_rendering.py
sql_engine: Redshift
---
SELECT
  fct_bookings_rows.metric_time__month
  , dim_listings.capacity AS listing__capacity
  , SUM(fct_bookings_rows.__family_bookings) AS family_bookings
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , DATE_TRUNC('month', ds) AS metric_time__month
    , listing_id AS listing
    , 1 AS __family_bookings
  FROM ***************************.fct_bookings
) fct_bookings_rows
INNER JOIN ***************************.dim_listings
  ON fct_bookings_rows.listing = dim_listings.listing_id
    AND fct_bookings_rows.metric_time__day >= dim_listings.active_from
    AND (
      fct_bookings_rows.metric_time__day < dim_listings.active_to
      OR dim_listings.active_to IS NULL
    )
WHERE dim_listings.capacity > 2
GROUP BY fct_bookings_rows.metric_time__month, dim_listings.capacity
