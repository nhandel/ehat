test_name: test_derived_metric_with_offset_window_and_granularity
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH bookings_by_quarter AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('quarter', ds) AS metric_time__quarter
    , SUM(1) AS bookings
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('quarter', ds)
)

, fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, bookings_2_weeks_ago_by_quarter AS (
  SELECT
    DATE_TRUNC('quarter', mf_time_spine.ds) AS metric_time__quarter
    , SUM(fct_bookings_rows.__bookings) AS bookings_2_weeks_ago
  FROM ***************************.mf_time_spine
  INNER JOIN fct_bookings_rows
    ON DATEADD(day, -14, mf_time_spine.ds) = fct_bookings_rows.metric_time__day
  GROUP BY DATE_TRUNC('quarter', mf_time_spine.ds)
)

SELECT
  metric_time__quarter
  , MAX(bookings_by_quarter.bookings) - MAX(bookings_2_weeks_ago_by_quarter.bookings_2_weeks_ago) AS bookings_growth_2_weeks
FROM bookings_by_quarter
FULL OUTER JOIN bookings_2_weeks_ago_by_quarter
  USING (metric_time__quarter)
GROUP BY metric_time__quarter
