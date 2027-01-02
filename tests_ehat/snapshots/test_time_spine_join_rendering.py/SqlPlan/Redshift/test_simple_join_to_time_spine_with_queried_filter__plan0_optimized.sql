test_name: test_simple_join_to_time_spine_with_queried_filter
test_filename: test_time_spine_join_rendering.py
docstring:
  Test case where metric fills nulls and filter is in group by. Should apply constraint twice.
sql_engine: Redshift
---
SELECT
  mf_time_spine.ds AS metric_time__day
  , bookings_fill_nulls_with_0_by_day_and_more.booking__is_instant
  , COALESCE(bookings_fill_nulls_with_0_by_day_and_more.__bookings_fill_nulls_with_0, 0) AS bookings_fill_nulls_with_0
FROM ***************************.mf_time_spine
INNER JOIN (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , is_instant AS booking__is_instant
    , SUM(1) AS __bookings_fill_nulls_with_0
  FROM ***************************.fct_bookings
  WHERE is_instant
  GROUP BY DATE_TRUNC('day', ds), is_instant
) bookings_fill_nulls_with_0_by_day_and_more
  ON mf_time_spine.ds = bookings_fill_nulls_with_0_by_day_and_more.metric_time__day
WHERE bookings_fill_nulls_with_0_by_day_and_more.booking__is_instant
