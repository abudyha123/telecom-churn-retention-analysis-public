-- =============================================================================
-- 03_churn_drivers.sql: which customer groups churn most?
-- Development customers (2,666), the same data as notebooks/01. The holdout is kept for the final model
-- evaluation. These are associations in one snapshot of data, not proof of cause.
-- =============================================================================

-- name: churn_by_service_calls
-- Question: At which number of customer service calls does churn jump, and how much of all churn
--           comes from customers at or above each level?
SELECT
    service_calls_group,
    COUNT(*)                                                                         AS customers,
    SUM(churned)                                                                     AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                           AS churn_rate,
    ROUND(CAST(SUM(COUNT(*)) OVER (ORDER BY service_calls_group DESC ROWS UNBOUNDED PRECEDING) AS DOUBLE)
          / SUM(COUNT(*)) OVER (), 4)                                                AS share_of_customers_at_or_above,
    ROUND(CAST(SUM(SUM(churned)) OVER (ORDER BY service_calls_group DESC ROWS UNBOUNDED PRECEDING) AS DOUBLE)
          / SUM(SUM(churned)) OVER (), 4)                                            AS share_of_churners_at_or_above
FROM development
GROUP BY service_calls_group
ORDER BY service_calls_group;

-- name: compound_risk_matrix
-- Question: Do an international plan and frequent service calls together carry more risk than either alone?
SELECT
    international_plan,
    SUM(CASE WHEN service_calls_risk = '0-3 calls' THEN 1 ELSE 0 END)                          AS customers_0_3_calls,
    ROUND(AVG(CASE WHEN service_calls_risk = '0-3 calls' THEN CAST(churned AS DOUBLE) END), 4)  AS churn_rate_0_3_calls,
    SUM(CASE WHEN service_calls_risk = '4+ calls' THEN 1 ELSE 0 END)                           AS customers_4plus_calls,
    ROUND(AVG(CASE WHEN service_calls_risk = '4+ calls' THEN CAST(churned AS DOUBLE) END), 4)   AS churn_rate_4plus_calls
FROM development
GROUP BY international_plan
ORDER BY international_plan;

-- name: churn_by_charge_band
-- Question: How does churn change with the size of the period bill, and which usage makes up the bill?
SELECT
    total_charge_band,
    COUNT(*)                                                 AS customers,
    SUM(churned)                                             AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                   AS churn_rate,
    ROUND(AVG(day_minutes), 1)                               AS avg_day_minutes,
    ROUND(SUM(day_charge) / SUM(total_charge), 3)            AS day_share_of_charges
FROM development
GROUP BY total_charge_band
ORDER BY MIN(total_charge);

-- name: state_differences
-- Question: Are state-level churn differences big enough to act on, with only 24-88 customers per state?
-- Each state's rate is compared with the average rate in standard errors (z-score). Across 51 states,
-- about 2-3 fall outside the 95% range (|z| > 1.96) by chance alone; |z| > 3.30 allows for 51 tests.
WITH overall AS (
    SELECT AVG(CAST(churned AS DOUBLE)) AS rate
    FROM development
),
states AS (
    SELECT state_name, COUNT(*) AS customers, AVG(CAST(churned AS DOUBLE)) AS churn_rate
    FROM development
    GROUP BY state_name
),
scored AS (
    SELECT s.state_name, s.customers, s.churn_rate,
           (s.churn_rate - o.rate) / SQRT(o.rate * (1 - o.rate) / s.customers) AS z_score
    FROM states AS s
    CROSS JOIN overall AS o
)
SELECT
    COUNT(*)                                                  AS states,
    MIN(customers)                                            AS fewest_customers,
    MAX(customers)                                            AS most_customers,
    SUM(CASE WHEN ABS(z_score) > 1.96 THEN 1 ELSE 0 END)      AS states_outside_95pct_range,
    ROUND(COUNT(*) * 0.05, 1)                                 AS expected_outside_by_chance,
    SUM(CASE WHEN ABS(z_score) > 3.30 THEN 1 ELSE 0 END)      AS states_outside_range_for_51_tests,
    ROUND(MAX(ABS(z_score)), 2)                               AS largest_abs_z_score
FROM scored;

-- name: states_furthest_from_average
-- Question: Which states look highest and lowest, and how far could a state of that size drift by chance?
WITH overall AS (
    SELECT AVG(CAST(churned AS DOUBLE)) AS rate
    FROM development
),
states AS (
    SELECT state_name, COUNT(*) AS customers, AVG(CAST(churned AS DOUBLE)) AS churn_rate
    FROM development
    GROUP BY state_name
)
SELECT
    s.state_name,
    s.customers,
    ROUND(s.churn_rate, 4)                                                         AS churn_rate,
    ROUND(1.96 * SQRT(o.rate * (1 - o.rate) / s.customers), 4)                     AS chance_margin_95,
    ROUND((s.churn_rate - o.rate) / SQRT(o.rate * (1 - o.rate) / s.customers), 2)  AS z_score
FROM states AS s
CROSS JOIN overall AS o
ORDER BY ABS(s.churn_rate - o.rate) / SQRT(o.rate * (1 - o.rate) / s.customers) DESC, s.state_name
LIMIT 8;
