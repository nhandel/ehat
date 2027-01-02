test_name: test_nested_offset_metric_with_non_queried_element_in_filter
test_filename: test_offset_metrics_with_filters.py
docstring:
  Tests that a non-queried filter element does not remain in the aggregation grain.
sql_engine: Redshift
expectation_description:
  The non-queried listing filter should be available for filtering the nested
  offset metric, but it should not remain part of the aggregation grain after
  filtering.
---
WITH mf_time_spine_rows AS (
  SELECT
    ds AS metric_time__day
  FROM ***************************.mf_time_spine
)

, bookings_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __bookings
  FROM ***************************.fct_bookings
  WHERE listing_id = '1'
  GROUP BY DATE_TRUNC('day', ds)
)

, bookings_offset_once_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , 2 * bookings_by_day.__bookings AS bookings_offset_once
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_by_day
    ON DATEADD(day, -5, mf_time_spine.ds) = bookings_by_day.metric_time__day
)

SELECT
  mf_time_spine_rows.metric_time__day
  , 2 * bookings_offset_once_by_day.bookings_offset_once AS bookings_offset_twice
FROM mf_time_spine_rows
INNER JOIN bookings_offset_once_by_day
  ON DATEADD(day, -2, mf_time_spine_rows.metric_time__day) = bookings_offset_once_by_day.metric_time__day
