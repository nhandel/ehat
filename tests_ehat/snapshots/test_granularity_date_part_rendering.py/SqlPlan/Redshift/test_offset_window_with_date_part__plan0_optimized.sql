test_name: test_offset_window_with_date_part
test_filename: test_granularity_date_part_rendering.py
sql_engine: Redshift
---
WITH bookings_by_extract_dow AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    CASE WHEN EXTRACT(dow FROM ds) = 0 THEN EXTRACT(dow FROM ds) + 7 ELSE EXTRACT(dow FROM ds) END AS metric_time__extract_dow
    , SUM(1) AS bookings
  FROM ***************************.fct_bookings
  GROUP BY CASE WHEN EXTRACT(dow FROM ds) = 0 THEN EXTRACT(dow FROM ds) + 7 ELSE EXTRACT(dow FROM ds) END
)

, fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, bookings_2_weeks_ago_by_extract_dow AS (
  SELECT
    CASE WHEN EXTRACT(dow FROM mf_time_spine.ds) = 0 THEN EXTRACT(dow FROM mf_time_spine.ds) + 7 ELSE EXTRACT(dow FROM mf_time_spine.ds) END AS metric_time__extract_dow
    , SUM(fct_bookings_rows.__bookings) AS bookings_2_weeks_ago
  FROM ***************************.mf_time_spine
  INNER JOIN fct_bookings_rows
    ON DATEADD(day, -14, mf_time_spine.ds) = fct_bookings_rows.metric_time__day
  GROUP BY CASE WHEN EXTRACT(dow FROM mf_time_spine.ds) = 0 THEN EXTRACT(dow FROM mf_time_spine.ds) + 7 ELSE EXTRACT(dow FROM mf_time_spine.ds) END
)

SELECT
  metric_time__extract_dow
  , MAX(bookings_by_extract_dow.bookings) - MAX(bookings_2_weeks_ago_by_extract_dow.bookings_2_weeks_ago) AS bookings_growth_2_weeks
FROM bookings_by_extract_dow
FULL OUTER JOIN bookings_2_weeks_ago_by_extract_dow
  USING (metric_time__extract_dow)
GROUP BY metric_time__extract_dow
