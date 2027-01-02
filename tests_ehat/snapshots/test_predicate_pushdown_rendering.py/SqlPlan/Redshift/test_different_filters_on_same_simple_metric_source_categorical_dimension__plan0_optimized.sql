test_name: test_different_filters_on_same_simple_metric_source_categorical_dimension
test_filename: test_predicate_pushdown_rendering.py
docstring:
  Tests rendering a query where multiple filters against the same simple-metric input dimension need to be an effective OR.

  This can be an issue where a derived metric takes in two filters that refer to the same dimension from the input
  measure source. If these filters are disjoint the predicate pushdown needs to ensure that all matching rows are
  returned, so we cannot simply push one filter or the other down, nor can we push them down as an AND - they
  must be an OR, since all relevant rows need to be returned to the requesting metrics.

  The metric listed here has one input that filters on bookings__is_instant and another that does not, which means
  the source input for the latter input must NOT have the filter applied to it.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  DATE_TRUNC('day', ds) AS metric_time__day
  , CAST(AVG(CAST(CASE WHEN is_instant THEN booking_value END AS DOUBLE PRECISION)) AS DOUBLE PRECISION) / CAST(NULLIF(MAX(booking_value), 0) AS DOUBLE PRECISION) AS instant_booking_fraction_of_max_value
FROM ***************************.fct_bookings
GROUP BY DATE_TRUNC('day', ds)
