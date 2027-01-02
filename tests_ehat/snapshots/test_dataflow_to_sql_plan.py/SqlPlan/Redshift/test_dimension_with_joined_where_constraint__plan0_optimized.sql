test_name: test_dimension_with_joined_where_constraint
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests querying 2 dimensions that require a join.
sql_engine: Redshift
---
SELECT
  dim_users_latest.home_state_latest AS user__home_state_latest
FROM ***************************.dim_listings_latest
FULL OUTER JOIN ***************************.dim_users_latest
  ON dim_listings_latest.user_id = dim_users_latest.user_id
WHERE dim_listings_latest.country = 'us'
GROUP BY dim_users_latest.home_state_latest
