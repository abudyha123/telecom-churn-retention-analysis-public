# SQL layer

DuckDB SQL over the processed files in `data/processed/`. Every query starts with the business question it answers. `notebooks/04_sql_checks.ipynb` runs all 30 queries, checks each analysis query against an independent pandas calculation, and compares the dashboard figures in `06_dashboard_checks.sql` with the DAX results exported from Power BI.

The queries follow the project's split. Analysis and the business-case backtest use the 2,666 development customers, ranked by their out-of-fold scores. The 667 holdout customers appear only in `split_check` and in `holdout_final_evaluation`, the locked model's final evaluation.

## How to run

From the repository root, with the [DuckDB command-line tool](https://duckdb.org):

```bash
duckdb -c ".read sql/00_setup.sql" -c ".read sql/03_churn_drivers.sql"
```

or `python run_all.py`, which also runs the checks notebook. `00_setup.sql` is the only DuckDB-specific file (`read_csv`). The analysis files use CTEs, window functions, `GROUPING SETS` and conditional aggregation, which carry over to other SQL databases with small type-name changes.

## Queries

| File | Query | Business question |
|---|---|---|
| `00_setup.sql` | (views) | `customers` (all 3,333), `development`, `backtest_scores`, `backtest` (development customers joined to their out-of-fold scores), `holdout_evaluation` and the `assumptions` table of illustrative business assumptions |
| `01_data_checks.sql` | `load_and_join` | Did the files load completely, with exactly one out-of-fold score per development customer and none for anyone else? |
| | `split_check` | Is the holdout comparable to the development data (size and churn rate only)? |
| | `value_checks` | Are values valid, and do derived fields agree with their sources? |
| | `score_checks` | Are scores in range, do tiers follow the 0.50 threshold, and is every rank used once? |
| | `rank_order` | Does the contact rank follow the risk score? |
| `02_churn_kpis.sql` | `headline_kpis` | How big is the churn problem? |
| | `kpis_by_plan` | How do the KPIs differ with and without each plan? |
| `03_churn_drivers.sql` | `churn_by_service_calls` | At which number of service calls does churn jump, and how much churn sits at or above each level? |
| | `compound_risk_matrix` | Do an international plan and frequent service calls carry more risk together? |
| | `churn_by_charge_band` | How does churn change with the period bill, and which usage makes up the bill? |
| | `state_differences` | Are state-level differences big enough to act on? |
| | `states_furthest_from_average` | Which states look extreme, and how far could they drift by chance? |
| `04_risk_tiers.sql` | `tier_summary` | How do the two risk tiers differ in churn? |
| | `churn_by_score_band` | Where along the score does churn change sharply? |
| | `gains_by_decile` | What share of churners does each tenth of the ranked list reach? |
| | `model_list_vs_rule_lists` | At the same list size, does the model's list beat lists built from simple risk signals? |
| | `holdout_final_evaluation` | How did the locked model perform on the 667 holdout customers it was not trained on? |
| `05_targeting_and_value.sql` | `value_per_contact_by_tier` | What is one contact worth in each tier, and what save rate breaks even? |
| | `optimal_lists` | Best list without a capacity limit, and best list within the 200-contact capacity (7.5% of customers) |
| | `capacity_gap` | How many high-risk customers does the capacity leave out, and what would calling them add? |
| | `capacity_scenarios` | What would other team sizes reach? |
| | `call_list` | What the capacity plan's call list looks like, in order (without the churn outcome) |
| | `sensitivity_grid` | How does estimated net value change with the save rate and the value per retained customer? |
| `06_dashboard_checks.sql` | `dashboard_kpis` | Do the dashboard's headline cards, contact plans and dollar figures match SQL? |
| | `dashboard_holdout_evaluation` | Do the holdout's final-evaluation cards match? |
| | `dashboard_tiers` | Does the churn-rate-by-tier chart match? |
| | `dashboard_lift_by_decile` | Does the lift chart match? |
| | `dashboard_sensitivity_grid` | Does the save rate × offer cost grid for the 200-contact plan match? |
| | `dashboard_profiles` | Do the customer-profile shares match? |
| | `dashboard_driver_charts` | Do the bars of the driver and score-band charts match? |

## What the queries show

- **Churn:** 388 of 2,666 development customers churned (14.6%), accounting for 15.9% of period charges. The holdout's churn rate (14.2%) is close to the development rate.
- **Service calls:** churn is 10–14% at 0–3 calls, 48% at 4 and 61% at 5 or more. The 7.9% of customers with 4+ calls account for 29% of churners.
- **International plan:** 43.7% churn, 3.0 times the average rate, and 68% for the 22 customers who also made 4+ service calls.
- **Bills:** churn is 6.0% at $60–69 of period charges, 36% at $70–79 and 78% at $80+. Day minutes rise with the bill.
- **States:** 3 of 51 states sit outside the range chance alone would produce (2.6 expected), and none once 51 comparisons are allowed for, so state is not a reliable basis for targeting.
- **Tiers:** 336 development customers (12.6%) score 0.50 or more out of fold. Of these, 98.5% churned, and they hold 85.3% of churners. The other 2,330 churn at 2.4%.
- **Capacity:** without a capacity limit, the best list is the whole high-risk tier (336 contacts, $9,830 of net value under the illustrative assumptions). Within the assumed 200 contacts, the best list is the 200 highest scores ($6,000). The 136 high-risk customers beyond capacity would add $3,830.
- **Holdout (final evaluation):** the locked model flagged 83 of the 667 holdout customers. All of them churned, and they were 87.4% of the holdout's churners.

Dollar figures use the illustrative business assumptions in `00_setup.sql` (7.5% capacity, $5 contact, $15 offer, 25% save rate and $200 per retained customer). They are not observed in the dataset. Churners on a list are outcomes observed in this dataset, so list results are a backtest, not a forecast.
