test_name: test_nested_derived_metric
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH fct_bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , COUNT(referrer_id) AS ref_bookings
    , SUM(1) AS bookings
    , SUM(CASE WHEN is_instant THEN 1 ELSE 0 END) AS instant
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, fct_bookings_by_day_2 AS (
  SELECT
    metric_time__day
    , bookings
    , (bookings - ref_bookings) * 1.0 / bookings AS non_referred
  FROM fct_bookings_by_day
)

SELECT
  metric_time__day
  , MAX(fct_bookings_by_day_2.non_referred) + (MAX(fct_bookings_by_day.instant) * 1.0 / MAX(fct_bookings_by_day_2.bookings)) AS instant_plus_non_referred_bookings_pct
FROM fct_bookings_by_day_2
FULL OUTER JOIN fct_bookings_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
