# Telecom Churn: Risk Scoring and Retention Targeting

A retention team can contact only a small share of its customers each cycle: which customers should it call first, how many, and is the campaign likely to pay for itself?

## Executive summary

**What I built:** an end-to-end analysis of 3,333 telecom customers that finds the signals associated with churn, ranks customers with a locked Random Forest risk score, turns the ranking into a capacity-limited contact plan with illustrative economics, and presents it in a Power BI dashboard. Python does the analysis and modelling, DuckDB SQL recomputes the answers, and every figure on the dashboard is checked against SQL.

- **Main result (backtest on 2,666 development customers, each scored by a model that never saw them):** the 12.6% of customers with the highest risk scores held **85.3% of all churners**, and **98.5% of them churned**, 6.8 times the average churn rate of 14.6%.
- **Targeting scenario:** at an assumed capacity of 200 contacts per cycle (7.5% of customers), calling the 200 highest scores reached 200 churners. Under illustrative business assumptions ($5 per contact, $15 offer, 25% save rate, $200 per save, none of them observed in the data), that plan is worth about **$6,000 per cycle**, and calling the whole high-risk tier (336 customers) about **$9,830**. Contacting the tier breaks even at a **10.2% save rate**.
- **Final model evaluation:** on 667 holdout customers, used once after the model was locked, the model flagged 83 customers, all of whom churned, and found **87% of the churners** (F1 0.933).
- **Recommendation:** call the high-risk tier in score order, and run the first cycle as a pilot with a random control group to measure the real save rate before scaling.

Full memo: [reports/business_case.md](reports/business_case.md) · Method and validation: [reports/methodology.md](reports/methodology.md)

## Dashboard

![Overview page of the Power BI dashboard](dashboard/screenshots/01_overview.png)

Five pages: [Overview](dashboard/screenshots/01_overview.png) · [Risk drivers](dashboard/screenshots/02_risk_drivers.png) · [High-risk tier](dashboard/screenshots/03_high_risk_tier.png) · [Contact plans](dashboard/screenshots/04_contact_plans.png) · [Value & sensitivity](dashboard/screenshots/05_value_sensitivity.png) · [PDF of all pages](dashboard/TelecomChurnRetention.pdf). The report is stored both as a single file (`TelecomChurnRetention.pbix`) and as a Power BI project (`TelecomChurnRetention.pbip`), whose model and visuals are plain text that can be reviewed line by line. The Value & sensitivity page has sliders for the four business assumptions. Details: [dashboard/README.md](dashboard/README.md).

## Key findings

All rates below are observed churn rates among the 2,666 development customers. They describe associations in one snapshot of data, not causes.

| Signal | Customers | Churn rate |
|---|---|---|
| All development customers | 2,666 | 14.6% |
| 4 or more customer service calls | 210 | 52.9% |
| International plan | 270 | 43.7% |
| Period charges of $70 or more | 414 | 41.5% |
| International plan **and** 4+ service calls | 22 | 68.2% |
| Neither an international plan nor 4+ calls | 2,208 | 7.9% |

- **Customer service calls are the strongest single signal.** Churn stays at 10–14% for 0–3 calls, then jumps to 48% at 4 calls. The 7.9% of customers with 4+ calls account for 28.6% of churners.
- **Churn rises sharply with period charges:** 6.0% at $60–69, 35.9% at $70–79 and 78.2% at $80 or more.
- **Voice mail plan holders churn less** (8.9% against 16.7%).
- **No detectable association** with area code, account length or state (state rates rest on only 24–88 customers each).

Driver analysis: [notebooks/01_churn_drivers.ipynb](notebooks/01_churn_drivers.ipynb)

## Retention targeting and business case

The business case is a **backtest**: every development customer is scored by one of five cross-validation models that was trained without them (out-of-fold scores), and the churners on each contact list are outcomes already in the data.

![Net value by number of customers contacted](reports/figures/targeting/04_net_value_by_contacts.png)

| Plan (base-case assumptions) | Contacts | Churners reached | Net value |
|---|---|---|---|
| Capacity plan: the 200 highest scores | 200 | 200 | $6,000 |
| Whole high-risk tier (score of 0.50 or more) | 336 | 331 | $9,830 |
| High-risk customers beyond capacity | 136 | 131 | $3,830 |
| Rule list: any of the three signals above | 784 | 339 | $1,270 |

- **The best list ends exactly at the high-risk tier.** Each high-risk contact is worth about $29 on average; each low-risk contact loses about $19, because low-risk customers churn at only 2.4%.
- **The score beats rules built from the same signals:** a rule list reaches as many churners (339) but needs 784 contacts instead of 336.
- **The ranking decision holds across the sensitivity grid** (save rates of 5–50%, $50–500 per save): wherever a campaign pays at all, it pays by contacting the high-risk tier, and contacting low-risk customers never pays. The assumptions decide whether to run the campaign and what it is worth, not whom to call.
- **Capacity trade-off:** 200 contacts reach 51.5% of churners. The 136 high-risk customers left over are mostly international plan holders (71%, against 11% of the top 200), a case for a second wave with a different offer.

Targeting analysis: [notebooks/03_retention_targeting.ipynb](notebooks/03_retention_targeting.ipynb) · Memo: [reports/business_case.md](reports/business_case.md)

## Model evaluation

The model was chosen on development data only, with rules fixed in advance: highest cross-validated F1 for the hyperparameters and the model, highest out-of-fold F1 for the threshold (0.50). The fitted model and threshold were then locked and evaluated once on the holdout.

| Metric (churn = positive class) | Development, 5-fold cross-validation | Holdout, used once |
|---|---|---|
| Precision | 0.985 | 1.000 (95% CI 0.957–1.000) |
| Recall | 0.853 | 0.874 (95% CI 0.790–0.933) |
| F1 | 0.914 | 0.933 |
| ROC-AUC | 0.921 | 0.932 |
| Accuracy | 0.977 | 0.982 (always predicting "no churn": 85.8%) |

Tuned alternatives scored lower in cross-validation (decision tree F1 0.907, logistic regression F1 0.619): churn here follows thresholds and combinations that a single linear boundary cannot represent. The output is a **risk score that ranks customers; it is not a calibrated probability**. Model notebook: [notebooks/02_churn_model.ipynb](notebooks/02_churn_model.ipynb)

## Workflow: Python, SQL and Power BI

| Step | Tool | Output |
|---|---|---|
| 1. Driver analysis | Python (pandas, SciPy, matplotlib) | Signals associated with churn, with tests and confidence intervals |
| 2. Model | Python (scikit-learn) | Locked Random Forest, threshold and one holdout evaluation (`models/`, `data/processed/holdout_predictions.csv`) |
| 3. Targeting backtest | Python | Out-of-fold scores, risk tiers, contact plans and value (`data/processed/backtest_scores.csv`, `customers.csv`) |
| 4. SQL layer | DuckDB | 30 queries, one business question each; analysis results checked against independent pandas calculations (21 checks) |
| 5. Dashboard | Power BI (TMDL model, 59 DAX measures, PBIR report) | Five-page report; all 189 dashboard values checked against SQL match to within 1e-9 |

Notebook 04 runs the SQL layer and both sets of checks. SQL details: [sql/README.md](sql/README.md)

## Recommendations

1. **Rank customers by risk score each cycle and call from the top.** Treat a score of 0.50 or more as the contact pool; at 200 contacts per cycle, carry the remaining high-risk customers into a second wave or add capacity.
2. **Do not spend spare capacity on low-risk customers.** At 2.4% churn, they cost more to contact than they could return under any assumption tested.
3. **Run the first cycle as a pilot.** Hold back a random control group inside the high-risk tier, measure the save rate, and scale only if it clears the 10% break-even with margin.
4. **Test the operational signals separately:** escalation at the 4th customer service call, the value of the international plan for light and heavy users, and offers for customers with high period charges, each against a control group.
5. **Re-validate the score on a later period** before using it routinely.

## Limitations

- **Artificial benchmark data:** patterns are cleaner than real customer data, which flatters both the model and the separation between tiers.
- **One snapshot, no dates:** the score identifies customers who resemble those who churned; the data cannot show that it flags churn in advance, and some service calls may be made while customers are already leaving.
- **No intervention data:** the save rate and the value of a save are assumptions, so every money figure is illustrative until a pilot measures them.
- **Small samples:** 388 development churners and 95 holdout churners, so results could move a few points on new data.

## Tech stack

Python 3.13 (pandas, NumPy, SciPy, scikit-learn, matplotlib, seaborn, Jupyter) · DuckDB SQL · Power BI Desktop (PBIP project with a TMDL semantic model, DAX measures and a PBIR report)

## Repository structure

```
├── data/
│   ├── raw/                  # original BigML files, unchanged (source and licence notes in data/README.md)
│   └── processed/            # scores and customer table written by the notebooks
├── notebooks/
│   ├── 01_churn_drivers.ipynb        # signals associated with churn (development data only)
│   ├── 02_churn_model.ipynb          # model selection, lock and one holdout evaluation
│   ├── 03_retention_targeting.ipynb  # risk tiers, gains, capacity, value and sensitivity (backtest)
│   └── 04_sql_checks.ipynb           # runs the SQL layer; checks it against pandas and the dashboard
├── sql/                      # DuckDB queries, one business question each
├── models/                   # locked Random Forest and its lock file (settings, threshold, metrics)
├── dashboard/                # Power BI report (PBIX and PBIP), page images, PDF and DAX check results
├── reports/
│   ├── business_case.md      # memo to a retention manager
│   ├── methodology.md        # data split, scoring, validation and development history
│   └── figures/              # charts saved by the notebooks
├── run_all.py                # re-runs every notebook in order
└── requirements.txt          # pinned package versions
```

## How to reproduce

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python run_all.py
```

`run_all.py` re-runs the four notebooks in order from the raw files: it rebuilds the model, the processed data and the figures, and notebook 04 re-runs every SQL and dashboard check. With the pinned versions (Python 3.13), a full run takes under two minutes and reproduced every committed output byte for byte when last checked on Linux.

To open the dashboard, open `dashboard/TelecomChurnRetention.pbix` in Power BI Desktop. To rebuild it from the project files instead, open `dashboard/TelecomChurnRetention.pbip`, point the `ProjectFolder` parameter to your copy of the repository (Transform data → Edit parameters) and refresh.

## Data and licence

The public BigML 80/20 split of a widely used, artificial telecom churn dataset: 2,666 development and 667 holdout customers. Source, licence notes and data dictionary: [data/README.md](data/README.md). Code and written analysis are under the [MIT licence](LICENSE); the data files are not.
