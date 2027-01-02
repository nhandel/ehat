test_name: test_join_to_timespine_metric_with_custom_granularity_filter_not_in_group_by
test_filename: test_custom_granularity.py
sql_engine: Redshift
---
WITH filtered_mf_time_spine AS (
  SELECT
    ds AS metric_time__day
  FROM ***************************.mf_time_spine
  WHERE alien_day = '2020-01-02'
)

, fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    1 AS __bookings_join_to_time_spine
    , DATE_TRUNC('day', ds) AS ds__day
  FROM ***************************.fct_bookings
)

, bookings_join_to_time_spine_by_day AS (
  SELECT
    fct_bookings_rows.ds__day AS metric_time__day
    , SUM(fct_bookings_rows.__bookings_join_to_time_spine) AS __bookings_join_to_time_spine
  FROM fct_bookings_rows
  INNER JOIN ***************************.mf_time_spine
    ON fct_bookings_rows.ds__day = mf_time_spine.ds
  WHERE mf_time_spine.alien_day = '2020-01-02'
  GROUP BY fct_bookings_rows.ds__day
)

SELECT
  filtered_mf_time_spine.metric_time__day
  , bookings_join_to_time_spine_by_day.__bookings_join_to_time_spine AS bookings_join_to_time_spine
FROM filtered_mf_time_spine
LEFT OUTER JOIN bookings_join_to_time_spine_by_day
  ON filtered_mf_time_spine.metric_time__day = bookings_join_to_time_spine_by_day.metric_time__day
