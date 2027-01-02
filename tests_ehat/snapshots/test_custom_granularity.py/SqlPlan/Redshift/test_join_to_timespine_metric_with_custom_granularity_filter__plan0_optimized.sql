test_name: test_join_to_timespine_metric_with_custom_granularity_filter
test_filename: test_custom_granularity.py
sql_engine: Redshift
---
WITH distinct_alien_day AS (
  SELECT
    alien_day AS metric_time__alien_day
  FROM ***************************.mf_time_spine
  WHERE alien_day = '2020-01-01'
  GROUP BY alien_day
)

, fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    1 AS __bookings_join_to_time_spine
    , DATE_TRUNC('day', ds) AS ds__day
  FROM ***************************.fct_bookings
)

, bookings_join_to_time_spine_by_alien_day AS (
  SELECT
    mf_time_spine.alien_day AS metric_time__alien_day
    , SUM(fct_bookings_rows.__bookings_join_to_time_spine) AS __bookings_join_to_time_spine
  FROM fct_bookings_rows
  INNER JOIN ***************************.mf_time_spine
    ON fct_bookings_rows.ds__day = mf_time_spine.ds
  WHERE mf_time_spine.alien_day = '2020-01-01'
  GROUP BY mf_time_spine.alien_day
)

SELECT
  distinct_alien_day.metric_time__alien_day
  , bookings_join_to_time_spine_by_alien_day.__bookings_join_to_time_spine AS bookings_join_to_time_spine
FROM distinct_alien_day
LEFT OUTER JOIN bookings_join_to_time_spine_by_alien_day
  ON distinct_alien_day.metric_time__alien_day = bookings_join_to_time_spine_by_alien_day.metric_time__alien_day
