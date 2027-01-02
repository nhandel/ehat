test_name: test_dimensions_requiring_join
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests querying 2 dimensions that require a join.
sql_engine: Redshift
---
SELECT
  dim_listings_latest.is_lux AS listing__is_lux_latest
  , dim_users_latest.home_state_latest AS user__home_state_latest
FROM ***************************.dim_listings_latest
FULL OUTER JOIN ***************************.dim_users_latest
  USING (user_id)
GROUP BY dim_listings_latest.is_lux, dim_users_latest.home_state_latest
