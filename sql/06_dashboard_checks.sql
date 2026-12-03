-- =============================================================================
-- 06_dashboard_checks.sql: the figures the Power BI dashboard shows, computed independently in SQL
-- notebooks/04_sql_checks.ipynb compares each result with the DAX results exported from the dashboard
-- (dashboard/checks/). Dollar figures use the illustrative business assumptions in 00_setup.sql.
-- Every figure except the holdout evaluation is the backtest on development customers (out-of-fold scores).
-- =============================================================================

-- name: dashboard_kpis
-- Question: Do the dashboard's headline cards, contact plans and dollar figures match SQL?
--           (development customers, with dollar figures at the base-case illustrative assumptions)
WITH base AS (
    SELECT
        COUNT(*)                                                                      AS customers,
        SUM(churned)                                                                  AS churned,
        AVG(CAST(churned AS DOUBLE))                                                  AS churn_rate,
        SUM(CASE WHEN risk_tier = 'High risk' THEN 1 ELSE 0 END)                      AS high_risk_customers,
        SUM(CASE WHEN risk_tier = 'High risk' THEN churned ELSE 0 END)                AS high_risk_churners,
        SUM(CASE WHEN risk_tier = 'Low risk' THEN 1 ELSE 0 END)                       AS low_risk_customers,
        SUM(CASE WHEN risk_tier = 'Low risk' THEN churned ELSE 0 END)                 AS low_risk_churners
    FROM backtest
),
plans AS (
    SELECT
        SUM(CASE WHEN r.contact_rank <= a.capacity THEN 1 ELSE 0 END)                                       AS capacity_contacts,
        SUM(CASE WHEN r.contact_rank <= a.capacity THEN r.churned ELSE 0 END)                               AS capacity_churners,
        SUM(CASE WHEN r.risk_tier = 'High risk' AND r.contact_rank > a.capacity THEN 1 ELSE 0 END)         AS beyond_capacity,
        SUM(CASE WHEN r.risk_tier = 'High risk' AND r.contact_rank > a.capacity THEN r.churned ELSE 0 END) AS churners_beyond_capacity
    FROM backtest AS r
    CROSS JOIN assumptions AS a
),
rates AS (
    SELECT b.*, p.*,
           CAST(b.high_risk_churners AS DOUBLE) / b.high_risk_customers AS high_risk_churn_rate,
           CAST(b.low_risk_churners AS DOUBLE) / b.low_risk_customers   AS low_risk_churn_rate
    FROM base AS b
    CROSS JOIN plans AS p
)
SELECT
    r.customers,
    r.churned                                                                                        AS churned_customers,
    r.churn_rate,
    r.high_risk_customers,
    r.high_risk_churn_rate,
    r.low_risk_churn_rate,
    CAST(r.high_risk_churners AS DOUBLE) / r.churned                                                 AS share_of_churners_in_tier,
    r.capacity_contacts,
    r.capacity_churners                                                                              AS capacity_churners_reached,
    r.high_risk_customers                                                                            AS high_risk_list_contacts,
    r.high_risk_churners                                                                             AS high_risk_list_churners,
    r.beyond_capacity                                                                                AS high_risk_beyond_capacity,
    r.churners_beyond_capacity,
    r.capacity_churners * a.save_rate * a.save_value - r.capacity_contacts * (a.contact_cost + a.offer_cost)
                                                                                                     AS capacity_plan_net_value,
    r.high_risk_churners * a.save_rate * a.save_value - r.high_risk_customers * (a.contact_cost + a.offer_cost)
                                                                                                     AS high_risk_list_net_value,
    (r.high_risk_churners - r.capacity_churners) * a.save_rate * a.save_value
        - (r.high_risk_customers - r.capacity_contacts) * (a.contact_cost + a.offer_cost)            AS net_value_beyond_capacity,
    r.capacity_contacts * (a.contact_cost + a.offer_cost) / (r.capacity_churners * a.save_value)     AS capacity_break_even_save_rate,
    r.high_risk_customers * (a.contact_cost + a.offer_cost) / (r.high_risk_churners * a.save_value)  AS high_risk_list_break_even_save_rate,
    r.high_risk_churn_rate * a.save_rate * a.save_value - (a.contact_cost + a.offer_cost)            AS net_value_per_high_risk_contact,
    r.low_risk_churn_rate * a.save_rate * a.save_value - (a.contact_cost + a.offer_cost)             AS net_value_per_low_risk_contact
FROM rates AS r
CROSS JOIN assumptions AS a;

-- name: dashboard_holdout_evaluation
-- Question: Do the dashboard's final-evaluation cards (locked model on the 667 holdout customers) match SQL?
SELECT
    COUNT(*)                                                                          AS holdout_customers,
    SUM(churned)                                                                      AS holdout_churners,
    SUM(flagged)                                                                      AS flagged,
    AVG(CAST(flagged AS DOUBLE))                                                      AS flagged_share,
    CAST(SUM(CASE WHEN flagged = 1 THEN churned ELSE 0 END) AS DOUBLE) / SUM(flagged) AS churn_rate_flagged,
    CAST(SUM(CASE WHEN flagged = 0 THEN churned ELSE 0 END) AS DOUBLE)
        / SUM(CASE WHEN flagged = 0 THEN 1 ELSE 0 END)                                AS churn_rate_not_flagged,
    CAST(SUM(CASE WHEN flagged = 1 THEN churned ELSE 0 END) AS DOUBLE) / SUM(churned) AS share_of_churners_flagged
FROM holdout_evaluation;

-- name: dashboard_tiers
-- Question: Does the dashboard's churn-rate-by-tier chart match SQL?
SELECT
    risk_tier,
    COUNT(*)                       AS customers,
    SUM(churned)                   AS churned,
    AVG(CAST(churned AS DOUBLE))   AS churn_rate
FROM backtest
GROUP BY risk_tier
ORDER BY risk_tier;

-- name: dashboard_lift_by_decile
-- Question: Does the dashboard's lift chart match SQL? (tenths of the ranked list by contact percentile)
SELECT
    CAST(FLOOR((contact_percentile - 1) / 10.0) AS INTEGER) + 1                        AS contact_decile,
    COUNT(*)                                                                           AS customers,
    SUM(churned)                                                                       AS churned,
    AVG(CAST(churned AS DOUBLE)) / (SELECT AVG(CAST(churned AS DOUBLE)) FROM backtest)  AS lift
FROM backtest
GROUP BY CAST(FLOOR((contact_percentile - 1) / 10.0) AS INTEGER) + 1
ORDER BY contact_decile;

-- name: dashboard_sensitivity_grid
-- Question: Does the dashboard's sensitivity grid (200-contact plan, save rate x offer cost) match SQL?
--           The value per retained customer and the contact cost stay at their base-case values.
WITH save_rates AS (
    SELECT * FROM (VALUES (5), (10), (15), (20), (25), (30), (40), (50)) AS t(save_rate_pct)
),
offer_costs AS (
    SELECT * FROM (VALUES (0), (5), (10), (15), (20), (30), (40)) AS t(offer_cost)
),
capacity_plan AS (
    SELECT COUNT(*) AS contacts, SUM(r.churned) AS churners
    FROM backtest AS r
    CROSS JOIN assumptions AS a
    WHERE r.contact_rank <= a.capacity
)
SELECT
    s.save_rate_pct,
    o.offer_cost,
    c.churners * (s.save_rate_pct / 100.0) * a.save_value - c.contacts * (a.contact_cost + o.offer_cost) AS net_value
FROM save_rates AS s
CROSS JOIN offer_costs AS o
CROSS JOIN capacity_plan AS c
CROSS JOIN assumptions AS a
ORDER BY s.save_rate_pct, o.offer_cost;

-- name: dashboard_profiles
-- Question: Do the dashboard's customer-profile shares match SQL? (a customer can show several profiles)
WITH groups AS (
    SELECT 'High-risk tier' AS customer_group, r.*
    FROM backtest AS r
    WHERE r.risk_tier = 'High risk'
    UNION ALL
    SELECT 'Called within capacity', r.*
    FROM backtest AS r
    CROSS JOIN assumptions AS a
    WHERE r.contact_rank <= a.capacity
    UNION ALL
    SELECT 'High risk beyond capacity', r.*
    FROM backtest AS r
    CROSS JOIN assumptions AS a
    WHERE r.risk_tier = 'High risk' AND r.contact_rank > a.capacity
)
SELECT
    customer_group,
    COUNT(*)                                                           AS customers,
    AVG(CASE WHEN customer_service_calls >= 4 THEN 1.0 ELSE 0.0 END)   AS share_4_plus_service_calls,
    AVG(CASE WHEN international_plan = 'Yes' THEN 1.0 ELSE 0.0 END)    AS share_international_plan,
    AVG(CASE WHEN total_charge >= 70 THEN 1.0 ELSE 0.0 END)            AS share_period_charges_70_plus,
    AVG(CASE WHEN voice_mail_plan = 'Yes' THEN 1.0 ELSE 0.0 END)       AS share_voice_mail_plan
FROM groups
GROUP BY customer_group
ORDER BY customer_group;

-- name: dashboard_driver_charts
-- Question: Do the bars and matrix cells on the dashboard's driver and score-band charts match SQL?
SELECT 'Service calls' AS chart, service_calls_group AS segment, COUNT(*) AS customers, SUM(churned) AS churned
FROM development
GROUP BY service_calls_group
UNION ALL
SELECT 'Period charges', total_charge_band, COUNT(*), SUM(churned)
FROM development
GROUP BY total_charge_band
UNION ALL
SELECT 'International plan', international_plan, COUNT(*), SUM(churned)
FROM development
GROUP BY international_plan
UNION ALL
SELECT 'Voice mail plan', voice_mail_plan, COUNT(*), SUM(churned)
FROM development
GROUP BY voice_mail_plan
UNION ALL
SELECT 'Plan x calls', international_plan || ' / ' || service_calls_risk, COUNT(*), SUM(churned)
FROM development
GROUP BY international_plan || ' / ' || service_calls_risk
UNION ALL
SELECT 'Score band',
       printf('%.1f–%.1f', FLOOR(risk_score * 10) / 10, FLOOR(risk_score * 10) / 10 + 0.1),
       COUNT(*), SUM(churned)
FROM backtest
GROUP BY printf('%.1f–%.1f', FLOOR(risk_score * 10) / 10, FLOOR(risk_score * 10) / 10 + 0.1)
ORDER BY chart, segment;
