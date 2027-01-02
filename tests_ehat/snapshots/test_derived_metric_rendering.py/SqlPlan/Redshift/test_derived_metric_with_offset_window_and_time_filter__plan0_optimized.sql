test_name: test_derived_metric_with_offset_window_and_time_filter
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS bookings
  FROM ***************************.fct_bookings
  WHERE DATE_TRUNC('day', ds) = '2020-01-01' or DATE_TRUNC('day', ds) = '2020-01-14'
  GROUP BY DATE_TRUNC('day', ds)
)

, filtered_mf_time_spine AS (
  SELECT
    ds AS metric_time__day
  FROM ***************************.mf_time_spine
  WHERE ds = '2020-01-01' or ds = '2020-01-14'
)

, bookings_by_day_2 AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __bookings
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookings_2_weeks_ago_by_day AS (
  SELECT
    filtered_mf_time_spine.metric_time__day
    , bookings_by_day_2.__bookings AS bookings_2_weeks_ago
  FROM filtered_mf_time_spine
  INNER JOIN bookings_by_day_2
    ON DATEADD(day, -14, filtered_mf_time_spine.metric_time__day) = bookings_by_day_2.metric_time__day
)

SELECT
  metric_time__day
  , MAX(bookings_by_day.bookings) - MAX(bookings_2_weeks_ago_by_day.bookings_2_weeks_ago) AS bookings_growth_2_weeks
FROM bookings_by_day
FULL OUTER JOIN bookings_2_weeks_ago_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
