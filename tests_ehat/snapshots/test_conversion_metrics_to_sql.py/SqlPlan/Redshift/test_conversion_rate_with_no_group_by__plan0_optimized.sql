test_name: test_conversion_rate_with_no_group_by
test_filename: test_conversion_metrics_to_sql.py
docstring:
  Test conversion metric with no group by data flow plan rendering.
sql_engine: Redshift
---
WITH overall_visits AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    SUM(1) AS __visits
  FROM ***************************.fct_visits
)

, fct_buys_with_fct_visits AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    fct_buys_rows.__buys
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY DATE_TRUNC('day', fct_visits.ds) DESC
    ) AS mf_internal_uuid__row_number
  FROM ***************************.fct_visits
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits.user_id = fct_buys_rows."user"
      AND DATE_TRUNC('day', fct_visits.ds) <= fct_buys_rows.metric_time__day
      AND DATE_TRUNC('day', fct_visits.ds) > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, overall_buys AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    SUM(__buys) AS __buys
  FROM fct_buys_with_fct_visits
  WHERE mf_internal_uuid__row_number = 1
)

SELECT
  CAST(MAX(overall_buys.__buys) AS DOUBLE PRECISION) / CAST(NULLIF(MAX(overall_visits.__visits), 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_7days
FROM overall_visits
CROSS JOIN overall_buys
