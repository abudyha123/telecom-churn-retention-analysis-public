-- =============================================================================
-- 04_risk_tiers.sql: does the risk score separate churners, and how well does a ranked list work?
-- Development customers with out-of-fold scores: the business-case backtest, where the tier cut-off and every
-- choice were made. The holdout appears only in the last query: the locked model's final evaluation.
-- =============================================================================

-- name: tier_summary
-- Question: How do the two risk tiers differ in churn? (development customers, out-of-fold scores)
SELECT
    risk_tier,
    COUNT(*)                                                                  AS customers,
    SUM(churned)                                                              AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                    AS churn_rate,
    ROUND(CAST(COUNT(*) AS DOUBLE) / SUM(COUNT(*)) OVER (), 4)                AS share_of_customers,
    ROUND(CAST(SUM(churned) AS DOUBLE) / SUM(SUM(churned)) OVER (), 4)        AS share_of_churners
FROM backtest
GROUP BY risk_tier
ORDER BY risk_tier;

-- name: churn_by_score_band
-- Question: Where along the score does churn change sharply? (the evidence for the 0.50 tier cut-off)
SELECT
    band_start,
    COUNT(*)                                 AS customers,
    SUM(churned)                             AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)   AS churn_rate
FROM (
    SELECT FLOOR(risk_score * 10) / 10 AS band_start, churned
    FROM backtest
) AS banded
GROUP BY band_start
ORDER BY band_start;

-- name: gains_by_decile
-- Question: Working down the ranked list, what share of churners does each tenth of the list reach?
WITH ranked AS (
    SELECT churned,
           ROW_NUMBER() OVER (ORDER BY contact_rank) AS list_position,
           COUNT(*) OVER ()                          AS list_size
    FROM backtest
),
deciles AS (
    SELECT CAST(CEIL(10.0 * list_position / list_size) AS INTEGER) AS decile,
           COUNT(*)                                                AS customers,
           SUM(churned)                                            AS churned
    FROM ranked
    GROUP BY CAST(CEIL(10.0 * list_position / list_size) AS INTEGER)
)
SELECT
    decile,
    customers,
    churned,
    ROUND(CAST(churned AS DOUBLE) / customers, 4)                                            AS churn_rate,
    ROUND((CAST(churned AS DOUBLE) / customers)
          / (CAST(SUM(churned) OVER () AS DOUBLE) / SUM(customers) OVER ()), 2)              AS lift,
    ROUND(CAST(SUM(churned) OVER (ORDER BY decile) AS DOUBLE) / SUM(churned) OVER (), 4)     AS cumulative_share_of_churners
FROM deciles
ORDER BY decile;

-- name: model_list_vs_rule_lists
-- Question: At the same list size, does the model's ranked list hold more churners than lists built from
--           the risk signals in the driver analysis?
WITH dev AS (
    SELECT customer_id, churned, customer_service_calls, international_plan, total_charge,
           ROW_NUMBER() OVER (ORDER BY contact_rank) AS list_position
    FROM backtest
),
model_curve AS (
    SELECT list_position,
           SUM(churned) OVER (ORDER BY list_position ROWS UNBOUNDED PRECEDING) AS churners_reached
    FROM dev
),
rule_members AS (
    SELECT '4+ service calls' AS rule_list, customer_id FROM dev WHERE customer_service_calls >= 4
    UNION ALL
    SELECT 'International plan', customer_id FROM dev WHERE international_plan = 'Yes'
    UNION ALL
    SELECT 'Period charges $70+', customer_id FROM dev WHERE total_charge >= 70
    UNION ALL
    SELECT 'Any of the three', customer_id FROM dev
    WHERE customer_service_calls >= 4 OR international_plan = 'Yes' OR total_charge >= 70
),
rule_lists AS (
    SELECT m.rule_list, COUNT(*) AS contacts, SUM(d.churned) AS rule_churners
    FROM rule_members AS m
    JOIN dev AS d ON d.customer_id = m.customer_id
    GROUP BY m.rule_list
)
SELECT
    l.rule_list,
    l.contacts,
    l.rule_churners,
    ROUND(CAST(l.rule_churners AS DOUBLE) / l.contacts, 4)       AS rule_hit_rate,
    c.churners_reached                                          AS model_churners,
    ROUND(CAST(c.churners_reached AS DOUBLE) / l.contacts, 4)    AS model_hit_rate
FROM rule_lists AS l
JOIN model_curve AS c ON c.list_position = l.contacts
ORDER BY l.contacts;

-- name: holdout_final_evaluation
-- Question: How did the locked model perform on the 667 holdout customers it was not trained on? This is
--           its final evaluation from notebooks/02 at the 0.50 threshold, by tier: the high-risk churn rate
--           is the precision and the high-risk share of churners is the recall. Nothing is set or changed from it.
SELECT
    risk_tier,
    COUNT(*)                                                                  AS customers,
    SUM(churned)                                                              AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                    AS churn_rate,
    ROUND(CAST(COUNT(*) AS DOUBLE) / SUM(COUNT(*)) OVER (), 4)                AS share_of_customers,
    ROUND(CAST(SUM(churned) AS DOUBLE) / SUM(SUM(churned)) OVER (), 4)        AS share_of_churners
FROM holdout_evaluation
GROUP BY risk_tier
ORDER BY risk_tier;
