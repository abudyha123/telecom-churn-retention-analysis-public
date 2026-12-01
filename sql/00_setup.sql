-- =============================================================================
-- 00_setup.sql: objects used by every other query
--
-- Run from the repository root, for example with the DuckDB command-line tool:
--   duckdb -c ".read sql/00_setup.sql" -c ".read sql/02_churn_kpis.sql"
-- or run notebooks/04_sql_checks.ipynb, which executes every file and checks the results.
--
-- This is the only DuckDB-specific file (read_csv). The analysis files use standard SQL.
--
-- Two roles for the two data files (see reports/methodology.md):
--   development (2,666 customers): every analysis and the business-case backtest, with out-of-fold scores
--   holdout (667 customers): only the locked model's final evaluation, written once by notebooks/02
-- =============================================================================

-- One row per customer (all 3,333, with a dataset column): plans, usage, period charges and whether the customer churned
CREATE OR REPLACE VIEW customers AS
SELECT * FROM read_csv('data/processed/customers.csv', header = true,
                       types = {'international_plan': 'VARCHAR', 'voice_mail_plan': 'VARCHAR'});  -- keep Yes/No as text

-- The 2,666 development customers: the only customers used for analysis and the backtest
CREATE OR REPLACE VIEW development AS
SELECT * FROM customers
WHERE dataset = 'Development';

-- Development customers only: out-of-fold risk score, risk tier and contact rank (from notebooks/03)
CREATE OR REPLACE VIEW backtest_scores AS
SELECT * FROM read_csv('data/processed/backtest_scores.csv', header = true);

-- Development customers joined to their out-of-fold scores (01_data_checks.sql confirms the join is one-to-one)
CREATE OR REPLACE VIEW backtest AS
SELECT d.*, s.cv_fold, s.risk_score, s.risk_tier, s.contact_rank, s.contact_percentile
FROM development AS d
JOIN backtest_scores AS s ON s.customer_id = d.customer_id;

-- The locked model's final evaluation on the 667 holdout customers (from notebooks/02).
-- Used only to report that evaluation: no threshold, list size or assumption is set from it.
CREATE OR REPLACE VIEW holdout_evaluation AS
SELECT holdout_row,
       actual_churn                                                   AS churned,
       predicted_churn                                                AS flagged,
       risk_score,
       CASE WHEN predicted_churn = 1 THEN 'High risk' ELSE 'Low risk' END AS risk_tier
FROM read_csv('data/processed/holdout_predictions.csv', header = true);

-- Illustrative business assumptions, not observed in the dataset (same base case as notebooks/03)
CREATE OR REPLACE TABLE assumptions AS
SELECT 5.0   AS contact_cost,     -- $ per customer contacted
       15.0  AS offer_cost,       -- $ per customer contacted; everyone contacted is assumed to take the offer
       0.25  AS save_rate,        -- share of contacted would-be churners who stay because of the contact
       200.0 AS save_value,       -- $ value of keeping one customer who would otherwise have left
       0.075 AS capacity_share,   -- share of customers the retention team can contact per cycle
       CAST(ROUND(0.075 * (SELECT COUNT(*) FROM development)) AS INTEGER) AS capacity;  -- 200 development customers
