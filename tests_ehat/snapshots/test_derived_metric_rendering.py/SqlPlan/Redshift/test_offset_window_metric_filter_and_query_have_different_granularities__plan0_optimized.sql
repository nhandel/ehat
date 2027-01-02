test_name: test_offset_window_metric_filter_and_query_have_different_granularities
test_filename: test_derived_metric_rendering.py
docstring:
  Test a query where an offset window metric is queried with one granularity and filtered by a different one.
sql_engine: Redshift
---
WITH filtered_mf_time_spine AS (
  SELECT
    ds AS metric_time__day
    , DATE_TRUNC('month', ds) AS metric_time__month
  FROM ***************************.mf_time_spine
  WHERE ds = '2020-01-01'
)

, booking_value_by_month AS (
  SELECT
    filtered_mf_time_spine.metric_time__month
    , SUM(fct_bookings.booking_value) AS booking_value
  FROM filtered_mf_time_spine
  INNER JOIN ***************************.fct_bookings
    ON DATEADD(week, -1, filtered_mf_time_spine.metric_time__day) = DATE_TRUNC('day', fct_bookings.ds)
  GROUP BY filtered_mf_time_spine.metric_time__month
)

, bookers_by_month AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('month', ds) AS metric_time__month
    , COUNT(DISTINCT guest_id) AS bookers
  FROM ***************************.fct_bookings
  WHERE DATE_TRUNC('day', ds) = '2020-01-01'
  GROUP BY DATE_TRUNC('month', ds)
)

SELECT
  metric_time__month
  , MAX(booking_value_by_month.booking_value) * 0.05 / MAX(bookers_by_month.bookers) AS booking_fees_last_week_per_booker_this_week
FROM booking_value_by_month
FULL OUTER JOIN bookers_by_month
  USING (metric_time__month)
GROUP BY metric_time__month
