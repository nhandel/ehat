test_name: test_cumulative_metric_with_metric_definition_filter
test_filename: test_cumulative_metric_rendering.py
docstring:
  Tests rendering a cumulative metric that has a filter defined in the YAML metric definition.
sql_engine: Redshift
---
-- Join Self Over Time Range
SELECT
  mf_time_spine.ds AS metric_time__day
  , SUM(revenue_by_day.__revenue) AS trailing_2_months_revenue_with_filter
FROM ***************************.mf_time_spine
INNER JOIN (
  SELECT
    DATE_TRUNC('day', fct_revenue.created_at) AS metric_time__day
    , SUM(fct_revenue.revenue) AS __revenue
  FROM ***************************.fct_revenue
  INNER JOIN ***************************.dim_users_latest
    ON fct_revenue.user_id = dim_users_latest.user_id
  WHERE dim_users_latest.home_state_latest = 'CA'
  GROUP BY DATE_TRUNC('day', fct_revenue.created_at)
) revenue_by_day
  ON revenue_by_day.metric_time__day <= mf_time_spine.ds
    AND revenue_by_day.metric_time__day > DATEADD(month, -2, mf_time_spine.ds)
GROUP BY mf_time_spine.ds
