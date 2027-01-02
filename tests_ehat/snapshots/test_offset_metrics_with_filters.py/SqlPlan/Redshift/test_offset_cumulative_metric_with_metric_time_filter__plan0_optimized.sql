test_name: test_offset_cumulative_metric_with_metric_time_filter
test_filename: test_offset_metrics_with_filters.py
docstring:
  Tests querying a cumulative metric that is offset with a filter on metric time.
sql_engine: Redshift
expectation_description:
  The metric_time filter should be applied on the time spine / output side of the
  cumulative offset, ideally by pushing it to the time spine before the join
  rather than inside the pre-offset cumulative input.
---
WITH filtered_mf_time_spine AS (
  SELECT
    ds AS metric_time__day
  FROM ***************************.mf_time_spine
  WHERE ds = '2020-01-01'
)

, bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __bookings
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookings_by_day_2 AS (
  -- Join Self Over Time Range
  SELECT
    mf_time_spine.ds AS metric_time__day
    , SUM(bookings_by_day.__bookings) AS __bookings
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_by_day
    ON bookings_by_day.metric_time__day <= mf_time_spine.ds
      AND bookings_by_day.metric_time__day > DATEADD(day, -7, mf_time_spine.ds)
  GROUP BY mf_time_spine.ds
)

SELECT
  filtered_mf_time_spine.metric_time__day
  , bookings_by_day_2.__bookings AS trailing_7_days_bookings_offset_1_week
FROM filtered_mf_time_spine
INNER JOIN bookings_by_day_2
  ON DATEADD(week, -1, filtered_mf_time_spine.metric_time__day) = bookings_by_day_2.metric_time__day
