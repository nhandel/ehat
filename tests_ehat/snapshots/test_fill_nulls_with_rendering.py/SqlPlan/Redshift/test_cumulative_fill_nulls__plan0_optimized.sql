test_name: test_cumulative_fill_nulls
test_filename: test_fill_nulls_with_rendering.py
sql_engine: Redshift
---
WITH distinct_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookers_fill_nulls_with_0_join_to_timespine_by_day AS (
  -- Join Self Over Time Range
  SELECT
    mf_time_spine.ds AS metric_time__day
    , COUNT(DISTINCT fct_bookings.guest_id) AS __bookers_fill_nulls_with_0_join_to_timespine
  FROM ***************************.mf_time_spine
  INNER JOIN distinct_day
    ON distinct_day.metric_time__day <= mf_time_spine.ds
      AND distinct_day.metric_time__day > DATEADD(day, -2, mf_time_spine.ds)
  INNER JOIN ***************************.fct_bookings
    ON distinct_day.metric_time__day = DATE_TRUNC('day', fct_bookings.ds)
  GROUP BY mf_time_spine.ds
)

SELECT
  mf_time_spine.ds AS metric_time__day
  , COALESCE(bookers_fill_nulls_with_0_join_to_timespine_by_day.__bookers_fill_nulls_with_0_join_to_timespine, 0) AS every_two_days_bookers_fill_nulls_with_0
FROM ***************************.mf_time_spine
LEFT OUTER JOIN bookers_fill_nulls_with_0_join_to_timespine_by_day
  ON mf_time_spine.ds = bookers_fill_nulls_with_0_join_to_timespine_by_day.metric_time__day
