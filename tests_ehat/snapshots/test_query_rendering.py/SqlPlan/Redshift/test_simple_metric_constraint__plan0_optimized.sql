test_name: test_simple_metric_constraint
test_filename: test_query_rendering.py
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __bookings
    , booking_value AS __average_booking_value
  FROM ***************************.fct_bookings
)

, fct_bookings_by_day AS (
  SELECT
    fct_bookings_rows.metric_time__day
    , AVG(CAST(fct_bookings_rows.__average_booking_value AS DOUBLE PRECISION)) AS average_booking_value
    , SUM(fct_bookings_rows.__bookings) AS bookings
  FROM fct_bookings_rows
  INNER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  WHERE dim_listings_latest.is_lux
  GROUP BY fct_bookings_rows.metric_time__day
)

, booking_value_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(booking_value) AS booking_value
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

SELECT
  metric_time__day
  , MAX(fct_bookings_by_day.average_booking_value) * MAX(fct_bookings_by_day.bookings) / NULLIF(MAX(booking_value_by_day.booking_value), 0) AS lux_booking_value_rate_expr
FROM fct_bookings_by_day
FULL OUTER JOIN booking_value_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
