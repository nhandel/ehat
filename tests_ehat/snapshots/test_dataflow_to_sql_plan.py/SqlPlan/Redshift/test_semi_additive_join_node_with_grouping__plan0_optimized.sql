test_name: test_semi_additive_join_node_with_grouping
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan using a SemiAdditiveJoinNode with a window_grouping.
sql_engine: Redshift
---
SELECT
  ds__day
  , ds__week
  , ds__month
  , ds__quarter
  , ds__year
  , ds__extract_year
  , ds__extract_quarter
  , ds__extract_month
  , ds__extract_day
  , ds__extract_dow
  , ds__extract_doy
  , ds_month__month
  , ds_month__quarter
  , ds_month__year
  , ds_month__extract_year
  , ds_month__extract_quarter
  , ds_month__extract_month
  , account__ds__day
  , account__ds__week
  , account__ds__month
  , account__ds__quarter
  , account__ds__year
  , account__ds__extract_year
  , account__ds__extract_quarter
  , account__ds__extract_month
  , account__ds__extract_day
  , account__ds__extract_dow
  , account__ds__extract_doy
  , account__ds_month__month
  , account__ds_month__quarter
  , account__ds_month__year
  , account__ds_month__extract_year
  , account__ds_month__extract_quarter
  , account__ds_month__extract_month
  , fct_accounts_rows."user"
  , account__user
  , account_type
  , account__account_type
  , __account_balance
  , __total_account_balance_first_day
  , __current_account_balance_by_user
  , __total_account_balance_first_day_of_month
FROM (
  -- Read Elements From Semantic Model 'accounts_source'
  -- Find MAX(ds__day) in each partition
  SELECT
    DATE_TRUNC('day', ds) AS ds__day
    , DATE_TRUNC('week', ds) AS ds__week
    , DATE_TRUNC('month', ds) AS ds__month
    , DATE_TRUNC('quarter', ds) AS ds__quarter
    , DATE_TRUNC('year', ds) AS ds__year
    , EXTRACT(year FROM ds) AS ds__extract_year
    , EXTRACT(quarter FROM ds) AS ds__extract_quarter
    , EXTRACT(month FROM ds) AS ds__extract_month
    , EXTRACT(day FROM ds) AS ds__extract_day
    , CASE WHEN EXTRACT(dow FROM ds) = 0 THEN EXTRACT(dow FROM ds) + 7 ELSE EXTRACT(dow FROM ds) END AS ds__extract_dow
    , EXTRACT(doy FROM ds) AS ds__extract_doy
    , DATE_TRUNC('month', ds_month) AS ds_month__month
    , DATE_TRUNC('quarter', ds_month) AS ds_month__quarter
    , DATE_TRUNC('year', ds_month) AS ds_month__year
    , EXTRACT(year FROM ds_month) AS ds_month__extract_year
    , EXTRACT(quarter FROM ds_month) AS ds_month__extract_quarter
    , EXTRACT(month FROM ds_month) AS ds_month__extract_month
    , DATE_TRUNC('day', ds) AS account__ds__day
    , DATE_TRUNC('week', ds) AS account__ds__week
    , DATE_TRUNC('month', ds) AS account__ds__month
    , DATE_TRUNC('quarter', ds) AS account__ds__quarter
    , DATE_TRUNC('year', ds) AS account__ds__year
    , EXTRACT(year FROM ds) AS account__ds__extract_year
    , EXTRACT(quarter FROM ds) AS account__ds__extract_quarter
    , EXTRACT(month FROM ds) AS account__ds__extract_month
    , EXTRACT(day FROM ds) AS account__ds__extract_day
    , CASE WHEN EXTRACT(dow FROM ds) = 0 THEN EXTRACT(dow FROM ds) + 7 ELSE EXTRACT(dow FROM ds) END AS account__ds__extract_dow
    , EXTRACT(doy FROM ds) AS account__ds__extract_doy
    , DATE_TRUNC('month', ds_month) AS account__ds_month__month
    , DATE_TRUNC('quarter', ds_month) AS account__ds_month__quarter
    , DATE_TRUNC('year', ds_month) AS account__ds_month__year
    , EXTRACT(year FROM ds_month) AS account__ds_month__extract_year
    , EXTRACT(quarter FROM ds_month) AS account__ds_month__extract_quarter
    , EXTRACT(month FROM ds_month) AS account__ds_month__extract_month
    , user_id AS "user"
    , user_id AS account__user
    , account_type
    , account_type AS account__account_type
    , account_balance AS __account_balance
    , account_balance AS __total_account_balance_first_day
    , account_balance AS __current_account_balance_by_user
    , account_balance AS __total_account_balance_first_day_of_month
    , MAX(DATE_TRUNC('day', ds)) OVER (PARTITION BY user_id) AS ds__day__complete
  FROM ***************************.fct_accounts
) fct_accounts_rows
WHERE ds__day = ds__day__complete
