-- =============================================================================
-- 01_data_checks.sql: is the data complete and consistent before any analysis?
-- Every problem count should be zero; notebooks/04_sql_checks.ipynb asserts this.
-- =============================================================================

-- name: load_and_join
-- Question: Did the files load completely, does every development customer have exactly one out-of-fold
--           score, and does no other customer have one?
SELECT
    (SELECT COUNT(*) FROM customers)                          AS customer_rows,
    (SELECT COUNT(DISTINCT customer_id) FROM customers)       AS distinct_customers,
    (SELECT COUNT(*) FROM development)                        AS development_rows,
    (SELECT COUNT(*) FROM backtest_scores)                    AS backtest_score_rows,
    (SELECT COUNT(DISTINCT customer_id) FROM backtest_scores) AS distinct_scored_customers,
    (SELECT COUNT(*) FROM backtest)                           AS joined_rows,
    (SELECT COUNT(*) FROM holdout_evaluation)                 AS holdout_evaluation_rows,
    (SELECT COUNT(*)
     FROM development AS d
     WHERE NOT EXISTS (SELECT 1 FROM backtest_scores AS s WHERE s.customer_id = d.customer_id)) AS development_without_score,
    (SELECT COUNT(*)
     FROM backtest_scores AS s
     WHERE NOT EXISTS (SELECT 1 FROM development AS d WHERE d.customer_id = s.customer_id))     AS scores_outside_development;

-- name: split_check
-- Question: Is the holdout comparable to the development data? (size and churn rate only, as in the
--           final evaluation in notebooks/02; no other holdout outcome is analysed)
SELECT
    dataset,
    COUNT(*)                                  AS customers,
    SUM(churned)                              AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)    AS churn_rate
FROM customers
GROUP BY dataset
ORDER BY dataset;

-- name: value_checks
-- Question: Are values in valid ranges, and do derived fields agree with the fields they come from?
SELECT
    SUM(CASE WHEN churned NOT IN (0, 1) THEN 1 ELSE 0 END)                                AS invalid_churn_flags,
    SUM(CASE WHEN churned = 1 AND churn_status <> 'Churned' THEN 1
             WHEN churned = 0 AND churn_status <> 'Retained' THEN 1
             ELSE 0 END)                                                                   AS churn_status_mismatches,
    SUM(CASE WHEN ABS(total_charge - (day_charge + eve_charge + night_charge + intl_charge)) > 0.005
             THEN 1 ELSE 0 END)                                                            AS total_charge_mismatches,
    SUM(CASE WHEN customer_service_calls < 0 OR total_minutes < 0 THEN 1 ELSE 0 END)      AS negative_values
FROM customers;

-- name: score_checks
-- Question: Are the out-of-fold scores in range, do tiers follow the 0.50 threshold, and is every rank used once?
SELECT
    SUM(CASE WHEN risk_score < 0 OR risk_score > 1 THEN 1 ELSE 0 END)                     AS scores_out_of_range,
    SUM(CASE WHEN risk_score >= 0.5 AND risk_tier <> 'High risk' THEN 1
             WHEN risk_score < 0.5 AND risk_tier <> 'Low risk' THEN 1
             ELSE 0 END)                                                                   AS tier_mismatches,
    COUNT(*) - COUNT(DISTINCT contact_rank)                                                AS duplicate_ranks,
    MIN(contact_rank)                                                                      AS first_rank,
    MAX(contact_rank)                                                                      AS last_rank
FROM backtest;

-- name: rank_order
-- Question: Does the contact rank follow the risk score (rank 1 = highest score)?
SELECT COUNT(*) AS rank_order_violations
FROM (
    SELECT risk_score,
           LAG(risk_score) OVER (ORDER BY contact_rank) AS previous_score
    FROM backtest_scores
) AS ordered
WHERE previous_score < risk_score;
