test_name: test_aliases_without_metrics
test_filename: test_alias_rendering.py
docstring:
  Tests a plan with an aliased dimension.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'listings_latest'
SELECT
  listing_id
  , capacity AS listing_capacity
FROM ***************************.dim_listings_latest
WHERE capacity > 2
GROUP BY listing_id, capacity
ORDER BY listing_capacity, listing_id
