test_name: test_multi_metric_fill_null
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH twice_bookings_fill_nulls_with_0_without_time_spine_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , 2 * COALESCE(SUM(1), 0) AS twice_bookings_fill_nulls_with_0_without_time_spine
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, listings_by_day AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    DATE_TRUNC('day', created_at) AS metric_time__day
    , SUM(1) AS listings
  FROM ***************************.dim_listings_latest
  GROUP BY DATE_TRUNC('day', created_at)
)

SELECT
  metric_time__day
  , MAX(twice_bookings_fill_nulls_with_0_without_time_spine_by_day.twice_bookings_fill_nulls_with_0_without_time_spine) AS twice_bookings_fill_nulls_with_0_without_time_spine
  , MAX(listings_by_day.listings) AS listings
FROM twice_bookings_fill_nulls_with_0_without_time_spine_by_day
FULL OUTER JOIN listings_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
