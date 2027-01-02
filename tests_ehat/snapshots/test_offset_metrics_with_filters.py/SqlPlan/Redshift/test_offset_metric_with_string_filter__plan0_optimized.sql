test_name: test_offset_metric_with_string_filter
test_filename: test_offset_metrics_with_filters.py
sql_engine: Redshift
expectation_description:
  This test uses TRUE as a placeholder for arbitrary opaque SQL. Opaque SQL
  predicates are not analyzed for safe splitting and are assumed not to reference
  aggregation time dimensions. The current expectation is that the filter should
  be pushed to the pre-aggregation branch. However, the appropriate behavior may
  be to not push at all.
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , 1 AS bookings
  FROM ***************************.fct_bookings
)

, bookings_by_day AS (
  SELECT
    metric_time__day
    , SUM(bookings) AS __bookings
  FROM fct_bookings_rows
  WHERE TRUE
  GROUP BY metric_time__day
)

SELECT
  mf_time_spine.ds AS metric_time__day
  , 2 * bookings_by_day.__bookings AS bookings_offset_once
FROM ***************************.mf_time_spine
INNER JOIN bookings_by_day
  ON DATEADD(day, -5, mf_time_spine.ds) = bookings_by_day.metric_time__day
