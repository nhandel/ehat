test_name: test_rendered_sql
test_filename: test_self_joins.py
docstring:
  Tests the SQL with a join to the employees, and then to the employees again for the manager.
sql_engine: Redshift
---
WITH self_join_employees_rows AS (
  -- Read Elements From Semantic Model 'employees'
  SELECT
    employee_id AS employee
    , manager_id AS manager
  FROM ***************************.self_join_employees
)

, self_join_employees_rows_2 AS (
  -- Read Elements From Semantic Model 'employees'
  SELECT
    employee_id AS employee
    , full_name
  FROM ***************************.self_join_employees
)

, self_join_employees_with_self_join_employees AS (
  SELECT
    self_join_employees_rows.employee
    , self_join_employees_rows_2.full_name AS manager__full_name
  FROM self_join_employees_rows
  LEFT OUTER JOIN self_join_employees_rows_2
    ON self_join_employees_rows.manager = self_join_employees_rows_2.employee
)

SELECT
  self_join_employees_with_self_join_employees.manager__full_name AS employee__manager__full_name
  , SUM(self_join_deals.amount) AS deal_total
FROM ***************************.self_join_deals
LEFT OUTER JOIN self_join_employees_with_self_join_employees
  ON self_join_deals.owner_id = self_join_employees_with_self_join_employees.employee
GROUP BY self_join_employees_with_self_join_employees.manager__full_name
