-- =============================================================================
-- 05_targeting_and_value.sql: who should the retention team call, how many, and is it worth it?
-- Business-case backtest on the 2,666 development customers, ranked by out-of-fold score.
-- Dollar figures use the illustrative business assumptions in 00_setup.sql (not observed in the dataset).
-- Churners on a list are outcomes observed in this dataset, so list results are a backtest, not a forecast.
-- =============================================================================

-- name: value_per_contact_by_tier
-- Question: Under the illustrative assumptions, what is one contact worth in each tier, and what save
--           rate would break even? (above 1.0 = never)
WITH tiers AS (
    SELECT risk_tier, COUNT(*) AS customers, AVG(CAST(churned AS DOUBLE)) AS churn_rate
    FROM backtest
    GROUP BY risk_tier
)
SELECT
    t.risk_tier,
    t.customers,
    ROUND(t.churn_rate, 4)                                                                    AS churn_rate,
    ROUND(t.churn_rate * a.save_rate * a.save_value - (a.contact_cost + a.offer_cost), 2)     AS net_value_per_contact,
    ROUND((a.contact_cost + a.offer_cost) / (t.churn_rate * a.save_value), 4)                AS break_even_save_rate
FROM tiers AS t
CROSS JOIN assumptions AS a
ORDER BY t.risk_tier;

-- name: optimal_lists
-- Question: Without a capacity limit, which list size gives the highest net value, and what is the best
--           list the capacity (7.5% of customers: 200 contacts) allows?
WITH curve AS (
    SELECT contact_rank                                                        AS contacts,
           SUM(churned) OVER (ORDER BY contact_rank ROWS UNBOUNDED PRECEDING) AS churners_reached
    FROM backtest
),
valued AS (
    SELECT c.contacts, c.churners_reached, a.capacity,
           c.churners_reached * a.save_rate * a.save_value - c.contacts * (a.contact_cost + a.offer_cost) AS net_value
    FROM curve AS c
    CROSS JOIN assumptions AS a
),
best AS (
    SELECT 'Unconstrained optimum' AS plan, contacts, churners_reached, net_value,
           ROW_NUMBER() OVER (ORDER BY net_value DESC, contacts) AS pick
    FROM valued
    UNION ALL
    SELECT 'Best list within capacity', contacts, churners_reached, net_value,
           ROW_NUMBER() OVER (ORDER BY net_value DESC, contacts)
    FROM valued
    WHERE contacts <= capacity
)
SELECT
    plan,
    contacts,
    churners_reached,
    ROUND(CAST(churners_reached AS DOUBLE) / contacts, 4)   AS hit_rate,
    ROUND(net_value, 2)                                     AS net_value
FROM best
WHERE pick = 1
ORDER BY contacts DESC;

-- name: capacity_gap
-- Question: How many high-risk customers does the 200-contact capacity leave out, what would calling them
--           add under the illustrative assumptions, and do they look different?
WITH high_risk AS (
    SELECT r.contact_rank, r.churned, r.customer_service_calls, r.international_plan, r.risk_score,
           CASE WHEN r.contact_rank <= a.capacity THEN 'Called within capacity'
                ELSE 'High risk, beyond capacity' END                                   AS capacity_group,
           r.churned * a.save_rate * a.save_value - (a.contact_cost + a.offer_cost)     AS net_value
    FROM backtest AS r
    CROSS JOIN assumptions AS a
    WHERE r.risk_tier = 'High risk'
)
SELECT
    capacity_group,
    COUNT(*)                                                              AS customers,
    SUM(churned)                                                          AS churned,
    ROUND(AVG(CAST(churned AS DOUBLE)), 4)                                AS churn_rate,
    ROUND(SUM(net_value), 2)                                              AS net_value,
    ROUND(AVG(CAST(customer_service_calls AS DOUBLE)), 3)                 AS avg_service_calls,
    ROUND(AVG(CASE WHEN international_plan = 'Yes' THEN 1.0 ELSE 0.0 END), 4) AS share_with_international_plan,
    ROUND(MIN(risk_score), 3)                                             AS lowest_score,
    ROUND(MAX(risk_score), 3)                                             AS highest_score
FROM high_risk
GROUP BY capacity_group
ORDER BY MIN(contact_rank);

-- name: capacity_scenarios
-- Question: For other team sizes, how many churners would the top of the ranked list have reached, and
--           what is the net value under the illustrative assumptions?
WITH curve AS (
    SELECT contact_rank                                                         AS contacts,
           SUM(churned) OVER (ORDER BY contact_rank ROWS UNBOUNDED PRECEDING)  AS churners_reached
    FROM backtest
),
scenarios AS (
    SELECT 100 AS contacts, 'Smaller team' AS scenario
    UNION ALL SELECT capacity, 'Assumed capacity' FROM assumptions
    UNION ALL SELECT COUNT(*), 'Whole high-risk tier' FROM backtest WHERE risk_tier = 'High risk'
    UNION ALL SELECT 500, 'Larger team'
    UNION ALL SELECT COUNT(*), 'Everyone' FROM backtest
)
SELECT
    s.scenario,
    s.contacts,
    ROUND(CAST(s.contacts AS DOUBLE) / (SELECT COUNT(*) FROM backtest), 4)              AS share_of_customers,
    c.churners_reached,
    ROUND(CAST(c.churners_reached AS DOUBLE) / s.contacts, 4)                          AS hit_rate,
    ROUND(CAST(c.churners_reached AS DOUBLE) / (SELECT SUM(churned) FROM backtest), 4)  AS share_of_churners,
    ROUND(c.churners_reached * a.save_rate * a.save_value
          - s.contacts * (a.contact_cost + a.offer_cost), 2)                           AS net_value
FROM scenarios AS s
JOIN curve AS c ON c.contacts = s.contacts
CROSS JOIN assumptions AS a
ORDER BY s.contacts;

-- name: call_list
-- Question: What does the capacity plan's call list look like? The 200 development customers it calls in the
--           backtest, in order. The churn outcome is left out on purpose: the team would not know it when calling.
SELECT
    r.contact_rank,
    r.customer_id,
    r.state,
    r.international_plan,
    r.voice_mail_plan,
    r.customer_service_calls,
    r.total_charge,
    ROUND(r.risk_score, 3) AS risk_score,
    r.risk_tier
FROM backtest AS r
CROSS JOIN assumptions AS a
WHERE r.contact_rank <= a.capacity
ORDER BY r.contact_rank;

-- name: sensitivity_grid
-- Question: How does the net value of calling the high-risk tier change with the two least certain inputs,
--           the save rate (rows) and the value per retained customer (columns)? (base costs)
WITH high_risk AS (
    SELECT COUNT(*) AS contacts, SUM(churned) AS churners
    FROM backtest
    WHERE risk_tier = 'High risk'
),
save_rates AS (
    SELECT 0.05 AS save_rate UNION ALL SELECT 0.10 UNION ALL SELECT 0.15
    UNION ALL SELECT 0.25 UNION ALL SELECT 0.35 UNION ALL SELECT 0.50
),
save_values AS (
    SELECT 50 AS save_value UNION ALL SELECT 100 UNION ALL SELECT 200 UNION ALL SELECT 300 UNION ALL SELECT 500
),
grid AS (
    SELECT s.save_rate, v.save_value,
           h.churners * s.save_rate * v.save_value - h.contacts * (a.contact_cost + a.offer_cost) AS net_value
    FROM high_risk AS h
    CROSS JOIN save_rates AS s
    CROSS JOIN save_values AS v
    CROSS JOIN assumptions AS a
)
SELECT
    save_rate,
    ROUND(SUM(CASE WHEN save_value = 50  THEN net_value END), 2) AS value_50,
    ROUND(SUM(CASE WHEN save_value = 100 THEN net_value END), 2) AS value_100,
    ROUND(SUM(CASE WHEN save_value = 200 THEN net_value END), 2) AS value_200,
    ROUND(SUM(CASE WHEN save_value = 300 THEN net_value END), 2) AS value_300,
    ROUND(SUM(CASE WHEN save_value = 500 THEN net_value END), 2) AS value_500
FROM grid
GROUP BY save_rate
ORDER BY save_rate;
