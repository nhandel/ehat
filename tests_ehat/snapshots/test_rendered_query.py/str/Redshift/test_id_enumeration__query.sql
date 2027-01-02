test_name: test_id_enumeration
test_filename: test_rendered_query.py
sql_engine: Redshift
---
WITH bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS bookings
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
  , MAX(bookings_by_day.bookings) AS bookings
  , MAX(listings_by_day.listings) AS listings
FROM bookings_by_day
FULL OUTER JOIN listings_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
