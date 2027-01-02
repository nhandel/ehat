test_name: test_window_metric_with_non_default_grains
test_filename: test_cumulative_metric_rendering.py
docstring:
  Tests rendering a query for a cumulative window metric queried with non-default grains.

  Uses both metric_time and agg_time_dimension. Excludes default grain.
sql_engine: Redshift
---
WITH distinct_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m AS (
  -- Join Self Over Time Range
  SELECT
    DATE_TRUNC('month', mf_time_spine.ds) AS booking__ds__month
    , mf_time_spine.ds AS metric_time__day
    , DATE_TRUNC('week', mf_time_spine.ds) AS metric_time__week
    , COUNT(DISTINCT fct_bookings.guest_id) AS __bookers_fill_nulls_with_0_join_to_timespine
  FROM ***************************.mf_time_spine
  INNER JOIN distinct_day
    ON distinct_day.metric_time__day <= mf_time_spine.ds
      AND distinct_day.metric_time__day > DATEADD(day, -2, mf_time_spine.ds)
  INNER JOIN ***************************.fct_bookings
    ON distinct_day.metric_time__day = DATE_TRUNC('day', fct_bookings.ds)
  GROUP BY
    DATE_TRUNC('month', mf_time_spine.ds)
    , mf_time_spine.ds
    , DATE_TRUNC('week', mf_time_spine.ds)
)

SELECT DISTINCT
  DATE_TRUNC('week', mf_time_spine.ds) AS metric_time__week
  , DATE_TRUNC('month', mf_time_spine.ds) AS booking__ds__month
  , FIRST_VALUE(COALESCE(bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m.__bookers_fill_nulls_with_0_join_to_timespine, 0)) OVER (
    PARTITION BY
      DATE_TRUNC('week', mf_time_spine.ds)
      , DATE_TRUNC('month', mf_time_spine.ds)
    ORDER BY mf_time_spine.ds
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
  ) AS every_two_days_bookers_fill_nulls_with_0
FROM ***************************.mf_time_spine
LEFT OUTER JOIN bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m
  ON DATE_TRUNC('week', mf_time_spine.ds) = bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m.metric_time__week
    AND DATE_TRUNC('month', mf_time_spine.ds) = bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m.booking__ds__month
    AND mf_time_spine.ds = bookers_fill_nulls_with_0_join_to_timespine_by_month_and_m.metric_time__day
