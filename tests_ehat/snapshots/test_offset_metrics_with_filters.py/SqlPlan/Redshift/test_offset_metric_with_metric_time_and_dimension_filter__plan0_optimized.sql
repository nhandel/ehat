test_name: test_offset_metric_with_metric_time_and_dimension_filter
test_filename: test_offset_metrics_with_filters.py
sql_engine: Redshift
expectation_description:
  The combined predicate should run after the offset join and before aggregation,
  when both the output date and country are available.
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, fct_bookings_with_dim_listings_latest AS (
  SELECT
    dim_listings_latest.country AS listing__country_latest
    , fct_bookings_rows.metric_time__day
    , fct_bookings_rows.__bookings
  FROM fct_bookings_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
)

SELECT
  mf_time_spine.ds AS metric_time__day
  , 2 * SUM(fct_bookings_with_dim_listings_latest.__bookings) AS bookings_offset_once
FROM ***************************.mf_time_spine
INNER JOIN fct_bookings_with_dim_listings_latest
  ON DATEADD(day, -5, mf_time_spine.ds) = fct_bookings_with_dim_listings_latest.metric_time__day
WHERE mf_time_spine.ds = '2020-01-01' AND fct_bookings_with_dim_listings_latest.listing__country_latest == 'us'
GROUP BY mf_time_spine.ds
