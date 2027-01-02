test_name: test_offset_metric_with_metric_time_filter
test_filename: test_offset_metrics_with_filters.py
sql_engine: Redshift
expectation_description:
  The metric_time filter should be applied on the time spine / output side of the
  offset join, ideally by pushing it to the time spine before the join rather than
  into the pre-offset metric input.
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

SELECT
  filtered_mf_time_spine.metric_time__day
  , 2 * bookings_by_day.__bookings AS bookings_offset_once
FROM filtered_mf_time_spine
INNER JOIN bookings_by_day
  ON DATEADD(day, -5, filtered_mf_time_spine.metric_time__day) = bookings_by_day.metric_time__day
