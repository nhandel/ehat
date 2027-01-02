test_name: test_conversion_rate_with_constant_properties
test_filename: test_conversion_metrics_to_sql.py
docstring:
  Test conversion metric with constant properties by data flow plan rendering.
sql_engine: Redshift
---
WITH visits_by_day_and_referrer_id AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , referrer_id AS visit__referrer_id
    , SUM(1) AS __visits
  FROM ***************************.fct_visits
  GROUP BY DATE_TRUNC('day', ds), referrer_id
)

, fct_visits_with_fct_buys AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    DATE_TRUNC('day', fct_visits.ds) AS metric_time__day
    , fct_visits.referrer_id AS visit__referrer_id
    , fct_buys_rows.__buys
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY
        DATE_TRUNC('day', fct_visits.ds) DESC
        , fct_visits.session_id
        , fct_visits.referrer_id
    ) AS mf_internal_uuid__row_number
  FROM ***************************.fct_visits
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , session_id
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits.user_id = fct_buys_rows."user"
      AND fct_visits.session_id = fct_buys_rows.session_id
      AND DATE_TRUNC('day', fct_visits.ds) <= fct_buys_rows.metric_time__day
      AND DATE_TRUNC('day', fct_visits.ds) > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, buys_by_day_and_referrer_id AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    metric_time__day
    , visit__referrer_id
    , SUM(__buys) AS __buys
  FROM fct_visits_with_fct_buys
  WHERE mf_internal_uuid__row_number = 1
  GROUP BY metric_time__day, visit__referrer_id
)

, visits_and_buys_by_day_and_referrer_id AS (
  SELECT
    metric_time__day
    , visit__referrer_id
    , MAX(visits_by_day_and_referrer_id.__visits) AS __visits
    , MAX(buys_by_day_and_referrer_id.__buys) AS __buys
  FROM visits_by_day_and_referrer_id
  FULL OUTER JOIN buys_by_day_and_referrer_id
    USING (visit__referrer_id, metric_time__day)
  GROUP BY metric_time__day, visit__referrer_id
)

SELECT
  metric_time__day
  , visit__referrer_id
  , CAST(__buys AS DOUBLE PRECISION) / CAST(NULLIF(__visits, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_by_session
FROM visits_and_buys_by_day_and_referrer_id
