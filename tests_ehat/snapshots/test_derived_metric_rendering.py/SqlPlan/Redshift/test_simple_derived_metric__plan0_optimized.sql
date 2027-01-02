test_name: test_simple_derived_metric
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  SUM(1) + SUM(CASE WHEN referrer_id IS NOT NULL THEN 1 ELSE 0 END) + SUM(CASE WHEN is_instant THEN 1 ELSE 0 END) + SUM(booking_value) AS test_simple_derived_metric
FROM ***************************.fct_bookings
