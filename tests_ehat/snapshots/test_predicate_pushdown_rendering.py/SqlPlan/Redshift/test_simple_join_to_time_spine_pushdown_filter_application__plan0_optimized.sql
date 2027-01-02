test_name: test_simple_join_to_time_spine_pushdown_filter_application
test_filename: test_predicate_pushdown_rendering.py
docstring:
  Tests rendering a query where we join to a time spine and query the filter input.

  This should produce a SQL query that applies the filter outside of the time spine join.
sql_engine: Redshift
---
SELECT
  mf_time_spine.ds AS metric_time__day
  , bookings_join_to_time_spine_by_day_and_more.booking__is_instant
  , bookings_join_to_time_spine_by_day_and_more.__bookings_join_to_time_spine AS bookings_join_to_time_spine
FROM ***************************.mf_time_spine
INNER JOIN (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , is_instant AS booking__is_instant
    , SUM(1) AS __bookings_join_to_time_spine
  FROM ***************************.fct_bookings
  WHERE is_instant
  GROUP BY DATE_TRUNC('day', ds), is_instant
) bookings_join_to_time_spine_by_day_and_more
  ON mf_time_spine.ds = bookings_join_to_time_spine_by_day_and_more.metric_time__day
WHERE bookings_join_to_time_spine_by_day_and_more.booking__is_instant
