test_name: test_conversion_metric_with_base_measure_filter
test_filename: test_conversion_metric_rendering.py
docstring:
  Test rendering a query against a conversion metric with a filter defined on its base_measure input.

  A filter attached at the point a metric's base input is declared (`base_measure`/`base_metric`) is distinct
  from that input's own definition-level filter, and previously was silently dropped during dataflow plan
  construction.
sql_engine: Redshift
---
WITH visits_by_day AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __visits
  FROM ***************************.fct_visits
  WHERE referrer_id = 'ref_id_01'
  GROUP BY DATE_TRUNC('day', ds)
)

, filtered_fct_visits AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , user_id AS "user"
    , referrer_id AS visit__referrer_id
  FROM ***************************.fct_visits
  WHERE referrer_id = 'ref_id_01'
)

, fct_visits_with_fct_buys AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    filtered_fct_visits.metric_time__day
    , fct_buys_rows.__buys
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY
        filtered_fct_visits.metric_time__day DESC
        , filtered_fct_visits.visit__referrer_id
    ) AS mf_internal_uuid__row_number
  FROM filtered_fct_visits
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON filtered_fct_visits."user" = fct_buys_rows."user"
      AND filtered_fct_visits.metric_time__day <= fct_buys_rows.metric_time__day
      AND filtered_fct_visits.metric_time__day > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, buys_by_day AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    metric_time__day
    , SUM(__buys) AS __buys
  FROM fct_visits_with_fct_buys
  WHERE mf_internal_uuid__row_number = 1
  GROUP BY metric_time__day
)

, visits_and_buys_by_day AS (
  SELECT
    metric_time__day
    , MAX(visits_by_day.__visits) AS __visits
    , MAX(buys_by_day.__buys) AS __buys
  FROM visits_by_day
  FULL OUTER JOIN buys_by_day
    USING (metric_time__day)
  GROUP BY metric_time__day
)

SELECT
  metric_time__day
  , CAST(__buys AS DOUBLE PRECISION) / CAST(NULLIF(__visits, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_with_base_measure_filter
FROM visits_and_buys_by_day
