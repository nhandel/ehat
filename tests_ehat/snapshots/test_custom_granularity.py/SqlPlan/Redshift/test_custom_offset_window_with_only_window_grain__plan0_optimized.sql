test_name: test_custom_offset_window_with_only_window_grain
test_filename: test_custom_granularity.py
sql_engine: Redshift
---
WITH mf_time_spine_rows AS (
  SELECT
    ds AS ds__day
    , alien_day AS ds__alien_day
  FROM ***************************.mf_time_spine
)

, lead_by_alien_day AS (
  -- Offset Custom Granularity
  SELECT
    alien_day AS ds__alien_day
    , LEAD(alien_day, 1) OVER (ORDER BY MIN(ds)) AS ds__alien_day__lead
  FROM ***************************.mf_time_spine
  GROUP BY alien_day
)

, mf_time_spine_by_day AS (
  -- Join Offset Custom Granularity to Base Granularity
  SELECT
    mf_time_spine_rows.ds__day
    , lead_by_alien_day.ds__alien_day__lead AS metric_time__alien_day
    , lead_by_alien_day.ds__alien_day__lead AS booking__ds__alien_day
  FROM mf_time_spine_rows
  INNER JOIN lead_by_alien_day
    ON mf_time_spine_rows.ds__alien_day = lead_by_alien_day.ds__alien_day
  WHERE ds__alien_day__lead IS NOT NULL
)

, fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

SELECT
  mf_time_spine_by_day.metric_time__alien_day
  , mf_time_spine_by_day.booking__ds__alien_day
  , SUM(fct_bookings_rows.__bookings) AS bookings_offset_one_alien_day
FROM mf_time_spine_by_day
INNER JOIN fct_bookings_rows
  ON mf_time_spine_by_day.ds__day = fct_bookings_rows.metric_time__day
GROUP BY
  mf_time_spine_by_day.metric_time__alien_day
  , mf_time_spine_by_day.booking__ds__alien_day
