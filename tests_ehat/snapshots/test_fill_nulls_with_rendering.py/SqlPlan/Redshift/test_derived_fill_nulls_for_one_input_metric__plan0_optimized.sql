test_name: test_derived_fill_nulls_for_one_input_metric
test_filename: test_fill_nulls_with_rendering.py
sql_engine: Redshift
---
WITH bookings_fill_nulls_with_0_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __bookings_fill_nulls_with_0
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookings_fill_nulls_with_0_by_day_2 AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , COALESCE(bookings_fill_nulls_with_0_by_day.__bookings_fill_nulls_with_0, 0) AS bookings_fill_nulls_with_0
  FROM ***************************.mf_time_spine
  LEFT OUTER JOIN bookings_fill_nulls_with_0_by_day
    ON mf_time_spine.ds = bookings_fill_nulls_with_0_by_day.metric_time__day
)

, bookings_2_weeks_ago_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_fill_nulls_with_0_by_day.__bookings_fill_nulls_with_0 AS bookings_2_weeks_ago
  FROM ***************************.mf_time_spine
  INNER JOIN bookings_fill_nulls_with_0_by_day
    ON DATEADD(day, -14, mf_time_spine.ds) = bookings_fill_nulls_with_0_by_day.metric_time__day
)

SELECT
  metric_time__day
  , COALESCE(MAX(bookings_fill_nulls_with_0_by_day_2.bookings_fill_nulls_with_0), 0) - MAX(bookings_2_weeks_ago_by_day.bookings_2_weeks_ago) AS bookings_growth_2_weeks_fill_nulls_with_0_for_non_offset
FROM bookings_fill_nulls_with_0_by_day_2
FULL OUTER JOIN bookings_2_weeks_ago_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
