test_name: test_filter_with_where_constraint_on_join_dim
test_filename: test_query_rendering.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a join between 1 simple-metric input and 2 dimensions.
sql_engine: Redshift
---
SELECT
  fct_bookings_rows.booking__is_instant
  , SUM(fct_bookings_rows.__bookings) AS bookings
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , is_instant AS booking__is_instant
    , 1 AS __bookings
  FROM ***************************.fct_bookings
) fct_bookings_rows
INNER JOIN ***************************.dim_listings_latest
  ON fct_bookings_rows.listing = dim_listings_latest.listing_id
WHERE dim_listings_latest.country = 'us'
GROUP BY fct_bookings_rows.booking__is_instant
