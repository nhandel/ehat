test_name: test_cumulative_metric_with_custom_granularity
test_filename: test_custom_granularity.py
sql_engine: Redshift
---
WITH revenue_by_day AS (
  -- Read Elements From Semantic Model 'revenue'
  SELECT
    DATE_TRUNC('day', created_at) AS metric_time__day
    , SUM(revenue) AS __revenue
  FROM ***************************.fct_revenue
  GROUP BY DATE_TRUNC('day', created_at)
)

, revenue_by_alien_day_and_day AS (
  -- Join Self Over Time Range
  SELECT
    mf_time_spine_2.alien_day AS metric_time__alien_day
    , mf_time_spine.ds AS metric_time__day
    , SUM(revenue_by_day.__revenue) AS __revenue
  FROM ***************************.mf_time_spine
  INNER JOIN revenue_by_day
    ON revenue_by_day.metric_time__day <= mf_time_spine.ds
      AND revenue_by_day.metric_time__day > DATEADD(month, -2, mf_time_spine.ds)
  LEFT OUTER JOIN ***************************.mf_time_spine mf_time_spine_2
    ON mf_time_spine.ds = mf_time_spine_2.ds
  GROUP BY mf_time_spine_2.alien_day, mf_time_spine.ds
)

SELECT DISTINCT
  metric_time__alien_day
  , AVG(CAST(__revenue AS DOUBLE PRECISION)) OVER (
    PARTITION BY metric_time__alien_day
  ) AS trailing_2_months_revenue
FROM revenue_by_alien_day_and_day
