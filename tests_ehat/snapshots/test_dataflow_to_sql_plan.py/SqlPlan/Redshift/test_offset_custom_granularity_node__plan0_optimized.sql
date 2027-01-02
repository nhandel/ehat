test_name: test_offset_custom_granularity_node
test_filename: test_dataflow_to_sql_plan.py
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
    , LEAD(alien_day, 3) OVER (ORDER BY MIN(ds)) AS ds__alien_day__lead
  FROM ***************************.mf_time_spine
  GROUP BY alien_day
)

SELECT
  mf_time_spine_rows.ds__day
  , lead_by_alien_day.ds__alien_day__lead AS metric_time__alien_day
FROM mf_time_spine_rows
INNER JOIN lead_by_alien_day
  ON mf_time_spine_rows.ds__alien_day = lead_by_alien_day.ds__alien_day
WHERE ds__alien_day__lead IS NOT NULL
