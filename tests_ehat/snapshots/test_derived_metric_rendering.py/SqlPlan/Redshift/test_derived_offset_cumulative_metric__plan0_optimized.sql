test_name: test_derived_offset_cumulative_metric
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH distinct_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, bookers_by_day AS (
  -- Join Self Over Time Range
  SELECT
    mf_time_spine.ds AS metric_time__day
    , COUNT(DISTINCT fct_bookings.guest_id) AS __bookers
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
  , bookers_by_day.__bookers AS every_2_days_bookers_2_days_ago
FROM ***************************.mf_time_spine
INNER JOIN bookers_by_day
  ON DATEADD(day, -2, mf_time_spine.ds) = bookers_by_day.metric_time__day
