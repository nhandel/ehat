test_name: test_derived_metric_with_offset_window_and_offset_to_grain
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

, month_start_bookings_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_by_day.__bookings AS month_start_bookings
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_by_day
    ON DATE_TRUNC('month', mf_time_spine.ds) = bookings_by_day.metric_time__day
)

, bookings_1_month_ago_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_by_day.__bookings AS bookings_1_month_ago
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_by_day
    ON DATEADD(month, -1, mf_time_spine.ds) = bookings_by_day.metric_time__day
)

SELECT
  metric_time__day
  , MAX(month_start_bookings_by_day.month_start_bookings) - MAX(bookings_1_month_ago_by_day.bookings_1_month_ago) AS bookings_month_start_compared_to_1_month_prior
FROM month_start_bookings_by_day
FULL OUTER JOIN bookings_1_month_ago_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
