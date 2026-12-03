# Dashboard (Power BI)

A five-page Power BI report for a retention manager: who churns, where the risk score separates churners, which customers to call with limited capacity and what a campaign could be worth under illustrative business assumptions.

The editable source is a Power BI project (`TelecomChurnRetention.pbip`). The data model is plain-text TMDL and the report is PBIR JSON, so every measure and visual can be read and reviewed in the repository. The rendered report is `TelecomChurnRetention.pdf`, with the five pages as images.

![Overview page](screenshots/01_overview.png)

## Pages

| Page | Question it answers |
|---|---|
| [Overview](screenshots/01_overview.png) | How big is churn, how well does the ranked list find churners and how do the two contact plans compare? |
| [Risk drivers](screenshots/02_risk_drivers.png) | Which customer groups churn most by service calls, period charges and plans, and how do the signals combine? It also explains why there is no state chart. |
| [High-risk tier](screenshots/03_high_risk_tier.png) | Where does the risk score separate churners, what do high-risk customers have in common and how did the locked model perform on the holdout? |
| [Contact plans](screenshots/04_contact_plans.png) | The 200-contact capacity example compared with the whole 336-customer high-risk tier, the 136 customers left outside capacity, gains and lift |
| [Value & sensitivity](screenshots/05_value_sensitivity.png) | Estimated net value under adjustable assumptions for the save rate, offer cost, value per retained customer and contact cost, with a save rate × offer cost grid |

## Reading the numbers

- **Backtest on development customers:** every page except the holdout panel uses the 2,666 development customers, each scored by a cross-validation model trained without them (out-of-fold scores). Counts, churn rates, churners reached and hit rates are outcomes already in the data, so list results are a backtest on known outcomes, not a forecast.
- **Holdout = final evaluation only:** the panel at the bottom left of the High-risk tier page shows the locked model's final evaluation on the 667 holdout customers (from `notebooks/02_churn_model.ipynb`). The two sets of scores come from different models and are never ranked together, and no list size or assumption is set from the holdout. Holdout results were also visible in earlier development runs, as the development history in `reports/methodology.md` explains.
- **Illustrative business assumptions, not observed in the dataset:** contact capacity (7.5% of customers, or 200 contacts), contact cost ($5), offer cost ($15), save rate (25%) and value per retained customer ($200, the `Save Value Assumption` table). Every dollar figure depends on them, and the Value & sensitivity page lets the reader change four of them. Contacting a customer does not guarantee retention.
- **Two plans:** the whole high-risk tier is the 336 development customers scoring 0.50 or more ($9,830 at the base case). The capacity example is the 200 highest scores ($6,000). The 136 high-risk customers beyond capacity would add $3,830.
- **Why the best list ends at the tier boundary:** under the base-case assumptions each extra high-risk contact still adds expected value, while low-risk customers churn too rarely (2.4%) to cover the cost of a contact. That is a result under these assumptions, not a general rule.
- **Color meaning:** orange = churned / high risk, blue = retained / low risk, gray = context (other groups, reference lines).

## Data model

- `development_customers` (the development rows of `data/processed/customers.csv`) and `backtest_scores` (`data/processed/backtest_scores.csv`), joined one-to-one on `customer_id`.
- `holdout_evaluation` (`data/processed/holdout_predictions.csv`): the locked model's holdout predictions, kept apart from the backtest with no relationship to it.
- Disconnected tables for the what-if sliders (`Save Rate Assumption`, `Offer Cost Assumption`, `Save Value Assumption`, `Contact Cost Assumption`), the sensitivity grid (`Grid Save Rate`, `Grid Offer Cost`), the plan comparison (`Contact Plan`) and the customer profile charts (`Customer Profile`).
- All 59 measures live in the `Metrics` table, in ten display folders: development customers, risk tiers, contact plans, illustrative assumptions, expected value, gains and value curves, plan comparison, customer profile, sensitivity grid and the holdout final evaluation. Contact-plan measures ignore the visuals' filters on purpose, so the 200- and 336-contact plans always describe all development customers.

## Opening the report

Open `TelecomChurnRetention.pbip` in Power BI Desktop, set the `ProjectFolder` parameter (Transform data → Edit parameters) to the folder that holds your copy of the repository, and select **Refresh**. The data cache is not stored with the project files, so the visuals stay empty until the first refresh. To view the report without Power BI Desktop, open `TelecomChurnRetention.pdf`.

The data source path is a parameter (default `C:\Projects\telecom-churn-retention-analysis`), so no personal folder path is stored in the project.

## Checks

The DAX queries in `TelecomChurnRetention.SemanticModel/DAXQueries/KPI checks.dax` return the figures the report shows: the headline cards, contact plans and estimated net value at the base case, the holdout's final-evaluation cards, the tier chart, lift by tenth of the list, the sensitivity grid, the customer profiles and every bar of the driver and score-band charts.

Their results were copied from Power BI Desktop's DAX query view into `checks/`. `notebooks/04_sql_checks.ipynb` recomputes the same figures in SQL (`sql/06_dashboard_checks.sql`) and compares them: all 189 values match to within 1e-9.
