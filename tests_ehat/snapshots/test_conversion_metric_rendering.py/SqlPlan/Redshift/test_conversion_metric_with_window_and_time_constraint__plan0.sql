test_name: test_conversion_metric_with_window_and_time_constraint
test_filename: test_conversion_metric_rendering.py
docstring:
  Test rendering a query against a conversion metric with a window, time constraint, and categorical filter.
sql_engine: Redshift
---
-- Write to DataTable
SELECT
  subq_24.metric_time__day
  , subq_24.visit__referrer_id
  , subq_24.visit_buy_conversion_rate_7days
FROM (
  -- Compute Metrics via Expressions
  SELECT
    subq_23.metric_time__day
    , subq_23.visit__referrer_id
    , CAST(subq_23.__buys AS DOUBLE PRECISION) / CAST(NULLIF(subq_23.__visits, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_7days
  FROM (
    -- Combine Aggregated Outputs
    SELECT
      COALESCE(subq_8.metric_time__day, subq_22.metric_time__day) AS metric_time__day
      , COALESCE(subq_8.visit__referrer_id, subq_22.visit__referrer_id) AS visit__referrer_id
      , MAX(subq_8.__visits) AS __visits
      , MAX(subq_22.__buys) AS __buys
    FROM (
      -- Aggregate Inputs for Simple Metrics
      SELECT
        subq_7.metric_time__day
        , subq_7.visit__referrer_id
        , SUM(subq_7.__visits) AS __visits
      FROM (
        -- Select: ['__visits', 'visit__referrer_id', 'metric_time__day']
        SELECT
          subq_6.metric_time__day
          , subq_6.visit__referrer_id
          , subq_6.__visits
        FROM (
          -- Constrain Output with WHERE
          SELECT
            subq_5.visits AS __visits
            , subq_5.visit__referrer_id
            , subq_5.metric_time__day
          FROM (
            -- Select: ['__visits', 'visit__referrer_id', 'metric_time__day']
            SELECT
              subq_4.metric_time__day
              , subq_4.visit__referrer_id
              , subq_4.__visits AS visits
            FROM (
              -- Constrain Time Range to [2020-01-01T00:00:00, 2020-01-02T23:59:59]
              SELECT
                subq_3.ds__day
                , subq_3.ds__week
                , subq_3.ds__month
                , subq_3.ds__quarter
                , subq_3.ds__year
                , subq_3.ds__extract_year
                , subq_3.ds__extract_quarter
                , subq_3.ds__extract_month
                , subq_3.ds__extract_day
                , subq_3.ds__extract_dow
                , subq_3.ds__extract_doy
                , subq_3.visit__ds__day
                , subq_3.visit__ds__week
                , subq_3.visit__ds__month
                , subq_3.visit__ds__quarter
                , subq_3.visit__ds__year
                , subq_3.visit__ds__extract_year
                , subq_3.visit__ds__extract_quarter
                , subq_3.visit__ds__extract_month
                , subq_3.visit__ds__extract_day
                , subq_3.visit__ds__extract_dow
                , subq_3.visit__ds__extract_doy
                , subq_3.metric_time__day
                , subq_3.metric_time__week
                , subq_3.metric_time__month
                , subq_3.metric_time__quarter
                , subq_3.metric_time__year
                , subq_3.metric_time__extract_year
                , subq_3.metric_time__extract_quarter
                , subq_3.metric_time__extract_month
                , subq_3.metric_time__extract_day
                , subq_3.metric_time__extract_dow
                , subq_3.metric_time__extract_doy
                , subq_3."user"
                , subq_3.session
                , subq_3.visit__user
                , subq_3.visit__session
                , subq_3.referrer_id
                , subq_3.visit__referrer_id
                , subq_3.__visits
                , subq_3.__visits_fill_nulls_with_0_join_to_timespine
              FROM (
                -- Metric Time Dimension 'ds'
                SELECT
                  subq_2.ds__day
                  , subq_2.ds__week
                  , subq_2.ds__month
                  , subq_2.ds__quarter
                  , subq_2.ds__year
                  , subq_2.ds__extract_year
                  , subq_2.ds__extract_quarter
                  , subq_2.ds__extract_month
                  , subq_2.ds__extract_day
                  , subq_2.ds__extract_dow
                  , subq_2.ds__extract_doy
                  , subq_2.visit__ds__day
                  , subq_2.visit__ds__week
                  , subq_2.visit__ds__month
                  , subq_2.visit__ds__quarter
                  , subq_2.visit__ds__year
                  , subq_2.visit__ds__extract_year
                  , subq_2.visit__ds__extract_quarter
                  , subq_2.visit__ds__extract_month
                  , subq_2.visit__ds__extract_day
                  , subq_2.visit__ds__extract_dow
                  , subq_2.visit__ds__extract_doy
                  , subq_2.ds__day AS metric_time__day
                  , subq_2.ds__week AS metric_time__week
                  , subq_2.ds__month AS metric_time__month
                  , subq_2.ds__quarter AS metric_time__quarter
                  , subq_2.ds__year AS metric_time__year
                  , subq_2.ds__extract_year AS metric_time__extract_year
                  , subq_2.ds__extract_quarter AS metric_time__extract_quarter
                  , subq_2.ds__extract_month AS metric_time__extract_month
                  , subq_2.ds__extract_day AS metric_time__extract_day
                  , subq_2.ds__extract_dow AS metric_time__extract_dow
                  , subq_2.ds__extract_doy AS metric_time__extract_doy
                  , subq_2."user"
                  , subq_2.session
                  , subq_2.visit__user
                  , subq_2.visit__session
                  , subq_2.referrer_id
                  , subq_2.visit__referrer_id
                  , subq_2.__visits
                  , subq_2.__visits_fill_nulls_with_0_join_to_timespine
                FROM (
                  -- Read Elements From Semantic Model 'visits_source'
                  SELECT
                    1 AS __visits
                    , 1 AS __visits_fill_nulls_with_0_join_to_timespine
                    , DATE_TRUNC('day', visits_source_src_28000.ds) AS ds__day
                    , DATE_TRUNC('week', visits_source_src_28000.ds) AS ds__week
                    , DATE_TRUNC('month', visits_source_src_28000.ds) AS ds__month
                    , DATE_TRUNC('quarter', visits_source_src_28000.ds) AS ds__quarter
                    , DATE_TRUNC('year', visits_source_src_28000.ds) AS ds__year
                    , EXTRACT(year FROM visits_source_src_28000.ds) AS ds__extract_year
                    , EXTRACT(quarter FROM visits_source_src_28000.ds) AS ds__extract_quarter
                    , EXTRACT(month FROM visits_source_src_28000.ds) AS ds__extract_month
                    , EXTRACT(day FROM visits_source_src_28000.ds) AS ds__extract_day
                    , CASE WHEN EXTRACT(dow FROM visits_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM visits_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM visits_source_src_28000.ds) END AS ds__extract_dow
                    , EXTRACT(doy FROM visits_source_src_28000.ds) AS ds__extract_doy
                    , visits_source_src_28000.referrer_id
                    , DATE_TRUNC('day', visits_source_src_28000.ds) AS visit__ds__day
                    , DATE_TRUNC('week', visits_source_src_28000.ds) AS visit__ds__week
                    , DATE_TRUNC('month', visits_source_src_28000.ds) AS visit__ds__month
                    , DATE_TRUNC('quarter', visits_source_src_28000.ds) AS visit__ds__quarter
                    , DATE_TRUNC('year', visits_source_src_28000.ds) AS visit__ds__year
                    , EXTRACT(year FROM visits_source_src_28000.ds) AS visit__ds__extract_year
                    , EXTRACT(quarter FROM visits_source_src_28000.ds) AS visit__ds__extract_quarter
                    , EXTRACT(month FROM visits_source_src_28000.ds) AS visit__ds__extract_month
                    , EXTRACT(day FROM visits_source_src_28000.ds) AS visit__ds__extract_day
                    , CASE WHEN EXTRACT(dow FROM visits_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM visits_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM visits_source_src_28000.ds) END AS visit__ds__extract_dow
                    , EXTRACT(doy FROM visits_source_src_28000.ds) AS visit__ds__extract_doy
                    , visits_source_src_28000.referrer_id AS visit__referrer_id
                    , visits_source_src_28000.user_id AS "user"
                    , visits_source_src_28000.session_id AS session
                    , visits_source_src_28000.user_id AS visit__user
                    , visits_source_src_28000.session_id AS visit__session
                  FROM ***************************.fct_visits visits_source_src_28000
                ) subq_2
              ) subq_3
              WHERE subq_3.metric_time__day BETWEEN '2020-01-01' AND '2020-01-02'
            ) subq_4
          ) subq_5
          WHERE visit__referrer_id = 'ref_id_01'
        ) subq_6
      ) subq_7
      GROUP BY subq_7.metric_time__day, subq_7.visit__referrer_id
    ) subq_8
    FULL OUTER JOIN (
      -- Aggregate Inputs for Simple Metrics
      SELECT
        subq_21.metric_time__day
        , subq_21.visit__referrer_id
        , SUM(subq_21.__buys) AS __buys
      FROM (
        -- Select: ['__buys', 'visit__referrer_id', 'metric_time__day']
        SELECT
          subq_20.metric_time__day
          , subq_20.visit__referrer_id
          , subq_20.__buys
        FROM (
          -- Select: ['__buys', 'visit__referrer_id', 'metric_time__day']
          SELECT
            subq_19.metric_time__day
            , subq_19.visit__referrer_id
            , subq_19.__buys
          FROM (
            -- Constrain Time Range to [2020-01-01T00:00:00, 2020-01-02T23:59:59]
            SELECT
              subq_18.metric_time__day
              , subq_18."user"
              , subq_18.visit__referrer_id
              , subq_18.__buys
              , subq_18.__visits
            FROM (
              -- Constrain Output with WHERE
              SELECT
                subq_17.buys AS __buys
                , subq_17.visits AS __visits
                , subq_17.visit__referrer_id
                , subq_17.metric_time__day
                , subq_17."user"
              FROM (
                -- Find conversions for user within the range of 7 day
                SELECT
                  subq_16.metric_time__day
                  , subq_16."user"
                  , subq_16.visit__referrer_id
                  , subq_16.__buys AS buys
                  , subq_16.__visits AS visits
                FROM (
                  -- Number the base events of each conversion, starting with the latest one
                  SELECT
                    subq_12.metric_time__day
                    , subq_12."user"
                    , subq_12.visit__referrer_id
                    , subq_12.__visits
                    , subq_15.__buys
                    , ROW_NUMBER() OVER (
                      PARTITION BY subq_15.mf_internal_uuid
                      ORDER BY subq_12.metric_time__day DESC, subq_12.visit__referrer_id
                    ) AS mf_internal_uuid__row_number
                  FROM (
                    -- Select: ['__visits', 'visit__referrer_id', 'metric_time__day', 'user']
                    SELECT
                      subq_11.metric_time__day
                      , subq_11."user"
                      , subq_11.visit__referrer_id
                      , subq_11.__visits
                    FROM (
                      -- Select: ['__visits', 'visit__referrer_id', 'metric_time__day', 'user']
                      SELECT
                        subq_10.metric_time__day
                        , subq_10."user"
                        , subq_10.visit__referrer_id
                        , subq_10.__visits
                      FROM (
                        -- Constrain Time Range to [2020-01-01T00:00:00, 2040-12-31T00:00:00]
                        SELECT
                          subq_9.ds__day
                          , subq_9.ds__week
                          , subq_9.ds__month
                          , subq_9.ds__quarter
                          , subq_9.ds__year
                          , subq_9.ds__extract_year
                          , subq_9.ds__extract_quarter
                          , subq_9.ds__extract_month
                          , subq_9.ds__extract_day
                          , subq_9.ds__extract_dow
                          , subq_9.ds__extract_doy
                          , subq_9.visit__ds__day
                          , subq_9.visit__ds__week
                          , subq_9.visit__ds__month
                          , subq_9.visit__ds__quarter
                          , subq_9.visit__ds__year
                          , subq_9.visit__ds__extract_year
                          , subq_9.visit__ds__extract_quarter
                          , subq_9.visit__ds__extract_month
                          , subq_9.visit__ds__extract_day
                          , subq_9.visit__ds__extract_dow
                          , subq_9.visit__ds__extract_doy
                          , subq_9.metric_time__day
                          , subq_9.metric_time__week
                          , subq_9.metric_time__month
                          , subq_9.metric_time__quarter
                          , subq_9.metric_time__year
                          , subq_9.metric_time__extract_year
                          , subq_9.metric_time__extract_quarter
                          , subq_9.metric_time__extract_month
                          , subq_9.metric_time__extract_day
                          , subq_9.metric_time__extract_dow
                          , subq_9.metric_time__extract_doy
                          , subq_9."user"
                          , subq_9.session
                          , subq_9.visit__user
                          , subq_9.visit__session
                          , subq_9.referrer_id
                          , subq_9.visit__referrer_id
                          , subq_9.__visits
                          , subq_9.__visits_fill_nulls_with_0_join_to_timespine
                        FROM (
                          -- Metric Time Dimension 'ds'
                          SELECT
                            subq_2.ds__day
                            , subq_2.ds__week
                            , subq_2.ds__month
                            , subq_2.ds__quarter
                            , subq_2.ds__year
                            , subq_2.ds__extract_year
                            , subq_2.ds__extract_quarter
                            , subq_2.ds__extract_month
                            , subq_2.ds__extract_day
                            , subq_2.ds__extract_dow
                            , subq_2.ds__extract_doy
                            , subq_2.visit__ds__day
                            , subq_2.visit__ds__week
                            , subq_2.visit__ds__month
                            , subq_2.visit__ds__quarter
                            , subq_2.visit__ds__year
                            , subq_2.visit__ds__extract_year
                            , subq_2.visit__ds__extract_quarter
                            , subq_2.visit__ds__extract_month
                            , subq_2.visit__ds__extract_day
                            , subq_2.visit__ds__extract_dow
                            , subq_2.visit__ds__extract_doy
                            , subq_2.ds__day AS metric_time__day
                            , subq_2.ds__week AS metric_time__week
                            , subq_2.ds__month AS metric_time__month
                            , subq_2.ds__quarter AS metric_time__quarter
                            , subq_2.ds__year AS metric_time__year
                            , subq_2.ds__extract_year AS metric_time__extract_year
                            , subq_2.ds__extract_quarter AS metric_time__extract_quarter
                            , subq_2.ds__extract_month AS metric_time__extract_month
                            , subq_2.ds__extract_day AS metric_time__extract_day
                            , subq_2.ds__extract_dow AS metric_time__extract_dow
                            , subq_2.ds__extract_doy AS metric_time__extract_doy
                            , subq_2."user"
                            , subq_2.session
                            , subq_2.visit__user
                            , subq_2.visit__session
                            , subq_2.referrer_id
                            , subq_2.visit__referrer_id
                            , subq_2.__visits
                            , subq_2.__visits_fill_nulls_with_0_join_to_timespine
                          FROM (
                            -- Read Elements From Semantic Model 'visits_source'
                            SELECT
                              1 AS __visits
                              , 1 AS __visits_fill_nulls_with_0_join_to_timespine
                              , DATE_TRUNC('day', visits_source_src_28000.ds) AS ds__day
                              , DATE_TRUNC('week', visits_source_src_28000.ds) AS ds__week
                              , DATE_TRUNC('month', visits_source_src_28000.ds) AS ds__month
                              , DATE_TRUNC('quarter', visits_source_src_28000.ds) AS ds__quarter
                              , DATE_TRUNC('year', visits_source_src_28000.ds) AS ds__year
                              , EXTRACT(year FROM visits_source_src_28000.ds) AS ds__extract_year
                              , EXTRACT(quarter FROM visits_source_src_28000.ds) AS ds__extract_quarter
                              , EXTRACT(month FROM visits_source_src_28000.ds) AS ds__extract_month
                              , EXTRACT(day FROM visits_source_src_28000.ds) AS ds__extract_day
                              , CASE WHEN EXTRACT(dow FROM visits_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM visits_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM visits_source_src_28000.ds) END AS ds__extract_dow
                              , EXTRACT(doy FROM visits_source_src_28000.ds) AS ds__extract_doy
                              , visits_source_src_28000.referrer_id
                              , DATE_TRUNC('day', visits_source_src_28000.ds) AS visit__ds__day
                              , DATE_TRUNC('week', visits_source_src_28000.ds) AS visit__ds__week
                              , DATE_TRUNC('month', visits_source_src_28000.ds) AS visit__ds__month
                              , DATE_TRUNC('quarter', visits_source_src_28000.ds) AS visit__ds__quarter
                              , DATE_TRUNC('year', visits_source_src_28000.ds) AS visit__ds__year
                              , EXTRACT(year FROM visits_source_src_28000.ds) AS visit__ds__extract_year
                              , EXTRACT(quarter FROM visits_source_src_28000.ds) AS visit__ds__extract_quarter
                              , EXTRACT(month FROM visits_source_src_28000.ds) AS visit__ds__extract_month
                              , EXTRACT(day FROM visits_source_src_28000.ds) AS visit__ds__extract_day
                              , CASE WHEN EXTRACT(dow FROM visits_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM visits_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM visits_source_src_28000.ds) END AS visit__ds__extract_dow
                              , EXTRACT(doy FROM visits_source_src_28000.ds) AS visit__ds__extract_doy
                              , visits_source_src_28000.referrer_id AS visit__referrer_id
                              , visits_source_src_28000.user_id AS "user"
                              , visits_source_src_28000.session_id AS session
                              , visits_source_src_28000.user_id AS visit__user
                              , visits_source_src_28000.session_id AS visit__session
                            FROM ***************************.fct_visits visits_source_src_28000
                          ) subq_2
                        ) subq_9
                        WHERE subq_9.metric_time__day BETWEEN '2020-01-01' AND '2040-12-31'
                      ) subq_10
                    ) subq_11
                  ) subq_12
                  INNER JOIN (
                    -- Add column with generated UUID
                    SELECT
                      subq_14.ds__day
                      , subq_14.ds__week
                      , subq_14.ds__month
                      , subq_14.ds__quarter
                      , subq_14.ds__year
                      , subq_14.ds__extract_year
                      , subq_14.ds__extract_quarter
                      , subq_14.ds__extract_month
                      , subq_14.ds__extract_day
                      , subq_14.ds__extract_dow
                      , subq_14.ds__extract_doy
                      , subq_14.ds_month__month
                      , subq_14.ds_month__quarter
                      , subq_14.ds_month__year
                      , subq_14.ds_month__extract_year
                      , subq_14.ds_month__extract_quarter
                      , subq_14.ds_month__extract_month
                      , subq_14.buy__ds__day
                      , subq_14.buy__ds__week
                      , subq_14.buy__ds__month
                      , subq_14.buy__ds__quarter
                      , subq_14.buy__ds__year
                      , subq_14.buy__ds__extract_year
                      , subq_14.buy__ds__extract_quarter
                      , subq_14.buy__ds__extract_month
                      , subq_14.buy__ds__extract_day
                      , subq_14.buy__ds__extract_dow
                      , subq_14.buy__ds__extract_doy
                      , subq_14.buy__ds_month__month
                      , subq_14.buy__ds_month__quarter
                      , subq_14.buy__ds_month__year
                      , subq_14.buy__ds_month__extract_year
                      , subq_14.buy__ds_month__extract_quarter
                      , subq_14.buy__ds_month__extract_month
                      , subq_14.metric_time__day
                      , subq_14.metric_time__week
                      , subq_14.metric_time__month
                      , subq_14.metric_time__quarter
                      , subq_14.metric_time__year
                      , subq_14.metric_time__extract_year
                      , subq_14.metric_time__extract_quarter
                      , subq_14.metric_time__extract_month
                      , subq_14.metric_time__extract_day
                      , subq_14.metric_time__extract_dow
                      , subq_14.metric_time__extract_doy
                      , subq_14."user"
                      , subq_14.session_id
                      , subq_14.buy__user
                      , subq_14.buy__session_id
                      , subq_14.__buys_null_filled
                      , subq_14.__buys
                      , subq_14.__buys_fill_nulls_with_0
                      , ROW_NUMBER() OVER () AS mf_internal_uuid
                    FROM (
                      -- Metric Time Dimension 'ds'
                      SELECT
                        subq_13.ds__day
                        , subq_13.ds__week
                        , subq_13.ds__month
                        , subq_13.ds__quarter
                        , subq_13.ds__year
                        , subq_13.ds__extract_year
                        , subq_13.ds__extract_quarter
                        , subq_13.ds__extract_month
                        , subq_13.ds__extract_day
                        , subq_13.ds__extract_dow
                        , subq_13.ds__extract_doy
                        , subq_13.ds_month__month
                        , subq_13.ds_month__quarter
                        , subq_13.ds_month__year
                        , subq_13.ds_month__extract_year
                        , subq_13.ds_month__extract_quarter
                        , subq_13.ds_month__extract_month
                        , subq_13.buy__ds__day
                        , subq_13.buy__ds__week
                        , subq_13.buy__ds__month
                        , subq_13.buy__ds__quarter
                        , subq_13.buy__ds__year
                        , subq_13.buy__ds__extract_year
                        , subq_13.buy__ds__extract_quarter
                        , subq_13.buy__ds__extract_month
                        , subq_13.buy__ds__extract_day
                        , subq_13.buy__ds__extract_dow
                        , subq_13.buy__ds__extract_doy
                        , subq_13.buy__ds_month__month
                        , subq_13.buy__ds_month__quarter
                        , subq_13.buy__ds_month__year
                        , subq_13.buy__ds_month__extract_year
                        , subq_13.buy__ds_month__extract_quarter
                        , subq_13.buy__ds_month__extract_month
                        , subq_13.ds__day AS metric_time__day
                        , subq_13.ds__week AS metric_time__week
                        , subq_13.ds__month AS metric_time__month
                        , subq_13.ds__quarter AS metric_time__quarter
                        , subq_13.ds__year AS metric_time__year
                        , subq_13.ds__extract_year AS metric_time__extract_year
                        , subq_13.ds__extract_quarter AS metric_time__extract_quarter
                        , subq_13.ds__extract_month AS metric_time__extract_month
                        , subq_13.ds__extract_day AS metric_time__extract_day
                        , subq_13.ds__extract_dow AS metric_time__extract_dow
                        , subq_13.ds__extract_doy AS metric_time__extract_doy
                        , subq_13."user"
                        , subq_13.session_id
                        , subq_13.buy__user
                        , subq_13.buy__session_id
                        , subq_13.__buys_null_filled
                        , subq_13.__buys
                        , subq_13.__buys_fill_nulls_with_0
                      FROM (
                        -- Read Elements From Semantic Model 'buys_source'
                        SELECT
                          1 AS __buys_null_filled
                          , 1 AS __buys
                          , 1 AS __buys_fill_nulls_with_0
                          , 1 AS __buys_month
                          , DATE_TRUNC('day', buys_source_src_28000.ds) AS ds__day
                          , DATE_TRUNC('week', buys_source_src_28000.ds) AS ds__week
                          , DATE_TRUNC('month', buys_source_src_28000.ds) AS ds__month
                          , DATE_TRUNC('quarter', buys_source_src_28000.ds) AS ds__quarter
                          , DATE_TRUNC('year', buys_source_src_28000.ds) AS ds__year
                          , EXTRACT(year FROM buys_source_src_28000.ds) AS ds__extract_year
                          , EXTRACT(quarter FROM buys_source_src_28000.ds) AS ds__extract_quarter
                          , EXTRACT(month FROM buys_source_src_28000.ds) AS ds__extract_month
                          , EXTRACT(day FROM buys_source_src_28000.ds) AS ds__extract_day
                          , CASE WHEN EXTRACT(dow FROM buys_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM buys_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM buys_source_src_28000.ds) END AS ds__extract_dow
                          , EXTRACT(doy FROM buys_source_src_28000.ds) AS ds__extract_doy
                          , DATE_TRUNC('month', buys_source_src_28000.ds_month) AS ds_month__month
                          , DATE_TRUNC('quarter', buys_source_src_28000.ds_month) AS ds_month__quarter
                          , DATE_TRUNC('year', buys_source_src_28000.ds_month) AS ds_month__year
                          , EXTRACT(year FROM buys_source_src_28000.ds_month) AS ds_month__extract_year
                          , EXTRACT(quarter FROM buys_source_src_28000.ds_month) AS ds_month__extract_quarter
                          , EXTRACT(month FROM buys_source_src_28000.ds_month) AS ds_month__extract_month
                          , DATE_TRUNC('day', buys_source_src_28000.ds) AS buy__ds__day
                          , DATE_TRUNC('week', buys_source_src_28000.ds) AS buy__ds__week
                          , DATE_TRUNC('month', buys_source_src_28000.ds) AS buy__ds__month
                          , DATE_TRUNC('quarter', buys_source_src_28000.ds) AS buy__ds__quarter
                          , DATE_TRUNC('year', buys_source_src_28000.ds) AS buy__ds__year
                          , EXTRACT(year FROM buys_source_src_28000.ds) AS buy__ds__extract_year
                          , EXTRACT(quarter FROM buys_source_src_28000.ds) AS buy__ds__extract_quarter
                          , EXTRACT(month FROM buys_source_src_28000.ds) AS buy__ds__extract_month
                          , EXTRACT(day FROM buys_source_src_28000.ds) AS buy__ds__extract_day
                          , CASE WHEN EXTRACT(dow FROM buys_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM buys_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM buys_source_src_28000.ds) END AS buy__ds__extract_dow
                          , EXTRACT(doy FROM buys_source_src_28000.ds) AS buy__ds__extract_doy
                          , DATE_TRUNC('month', buys_source_src_28000.ds_month) AS buy__ds_month__month
                          , DATE_TRUNC('quarter', buys_source_src_28000.ds_month) AS buy__ds_month__quarter
                          , DATE_TRUNC('year', buys_source_src_28000.ds_month) AS buy__ds_month__year
                          , EXTRACT(year FROM buys_source_src_28000.ds_month) AS buy__ds_month__extract_year
                          , EXTRACT(quarter FROM buys_source_src_28000.ds_month) AS buy__ds_month__extract_quarter
                          , EXTRACT(month FROM buys_source_src_28000.ds_month) AS buy__ds_month__extract_month
                          , buys_source_src_28000.user_id AS "user"
                          , buys_source_src_28000.session_id
                          , buys_source_src_28000.user_id AS buy__user
                          , buys_source_src_28000.session_id AS buy__session_id
                        FROM ***************************.fct_buys buys_source_src_28000
                      ) subq_13
                    ) subq_14
                  ) subq_15
                    ON subq_12."user" = subq_15."user"
                      AND subq_12.metric_time__day <= subq_15.metric_time__day
                      AND subq_12.metric_time__day > DATEADD(day, -7, subq_15.metric_time__day)
                ) subq_16
                WHERE subq_16.mf_internal_uuid__row_number = 1
              ) subq_17
              WHERE visit__referrer_id = 'ref_id_01'
            ) subq_18
            WHERE subq_18.metric_time__day BETWEEN '2020-01-01' AND '2020-01-02'
          ) subq_19
        ) subq_20
      ) subq_21
      GROUP BY subq_21.metric_time__day, subq_21.visit__referrer_id
    ) subq_22
      ON subq_8.visit__referrer_id = subq_22.visit__referrer_id
        AND subq_8.metric_time__day = subq_22.metric_time__day
    GROUP BY
      COALESCE(subq_8.metric_time__day, subq_22.metric_time__day)
      , COALESCE(subq_8.visit__referrer_id, subq_22.visit__referrer_id)
  ) subq_23
) subq_24
