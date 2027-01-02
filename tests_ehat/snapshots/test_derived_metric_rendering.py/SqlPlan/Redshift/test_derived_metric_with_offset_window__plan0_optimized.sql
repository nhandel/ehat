test_name: test_derived_metric_with_offset_window
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __bookings
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookings_2_weeks_ago_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_by_day.__bookings AS bookings_2_weeks_ago
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_by_day
    ON DATEADD(day, -14, mf_time_spine.ds) = bookings_by_day.metric_time__day
)

SELECT
  metric_time__day
  , MAX(bookings_by_day.__bookings) - MAX(bookings_2_weeks_ago_by_day.bookings_2_weeks_ago) AS bookings_growth_2_weeks
FROM bookings_by_day
FULL OUTER JOIN bookings_2_weeks_ago_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
