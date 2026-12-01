-- =============================================================================
-- 02_churn_kpis.sql: how big is the churn problem?
-- Development customers (2,666). "Period charges" are the charges in the data's billing period
-- (the period is not documented); they are not customer lifetime value.
-- =============================================================================

-- name: headline_kpis
-- Question: How many customers churned, and what share of period charges did they account for?
SELECT
    COUNT(*)                                                                               AS customers,
    SUM(churned)                                                                           AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                                 AS churn_rate,
    ROUND(AVG(CAST(customer_service_calls AS DOUBLE)), 2)                                  AS avg_service_calls,
    ROUND(SUM(total_charge), 2)                                                            AS period_charges,
    ROUND(SUM(CASE WHEN churned = 1 THEN total_charge ELSE 0 END) / SUM(total_charge), 4)  AS share_of_charges_from_churned
FROM development;

-- name: kpis_by_plan
-- Question: How do the same KPIs differ for customers with and without each plan?
SELECT
    CASE WHEN GROUPING(international_plan) = 0 THEN 'International plan: ' || international_plan
         WHEN GROUPING(voice_mail_plan) = 0 THEN 'Voice mail plan: ' || voice_mail_plan
         ELSE 'All development customers' END                                              AS segment,
    COUNT(*)                                                                               AS customers,
    SUM(churned)                                                                           AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                                 AS churn_rate,
    ROUND(AVG(CAST(churned AS DOUBLE)) / (SELECT AVG(CAST(churned AS DOUBLE)) FROM development), 2)
                                                                                           AS times_average_rate,
    ROUND(SUM(CASE WHEN churned = 1 THEN total_charge ELSE 0 END) / SUM(total_charge), 4)  AS share_of_charges_from_churned,
    ROUND(AVG(CAST(customer_service_calls AS DOUBLE)), 2)                                  AS avg_service_calls
FROM development
GROUP BY GROUPING SETS ((), (international_plan), (voice_mail_plan))
ORDER BY segment;
