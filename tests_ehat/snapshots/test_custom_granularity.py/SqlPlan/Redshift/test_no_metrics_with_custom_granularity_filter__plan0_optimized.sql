test_name: test_no_metrics_with_custom_granularity_filter
test_filename: test_custom_granularity.py
docstring:
  Group by items only queried with a filter on a custom grain, where that grain is not used in the group by.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'listings_latest'
SELECT
  DATE_TRUNC('day', dim_listings_latest.created_at) AS listing__ds__day
FROM ***************************.dim_listings_latest
INNER JOIN ***************************.mf_time_spine
  ON DATE_TRUNC('day', dim_listings_latest.created_at) = mf_time_spine.ds
WHERE mf_time_spine.alien_day = '2020-01-01'
GROUP BY DATE_TRUNC('day', dim_listings_latest.created_at)
