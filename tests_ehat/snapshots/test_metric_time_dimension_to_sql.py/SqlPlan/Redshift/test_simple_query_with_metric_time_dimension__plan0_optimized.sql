test_name: test_simple_query_with_metric_time_dimension
test_filename: test_metric_time_dimension_to_sql.py
docstring:
  Tests building a query that uses simple-metric inputs defined from 2 different time dimensions.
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

, booking_payments_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', paid_at) AS metric_time__day
    , SUM(booking_value) AS booking_payments
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', paid_at)
)

SELECT
  metric_time__day
  , MAX(bookings_by_day.bookings) AS bookings
  , MAX(booking_payments_by_day.booking_payments) AS booking_payments
FROM bookings_by_day
FULL OUTER JOIN booking_payments_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
