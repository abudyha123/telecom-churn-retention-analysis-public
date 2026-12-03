<div align="center">

# Telecom Churn: Risk Scoring and Retention Targeting

**A retention team can call only a small share of its customers each cycle: who should it call first, how many, and will the campaign pay for itself?**

An end-to-end analysis of 3,333 telecom customers: churn drivers in Python, a locked Random Forest risk score, a DuckDB SQL layer and a Power BI dashboard that turn the ranking into a contact plan.

[Website](https://abudyha123.github.io/telecom-churn-retention-analysis-public/) &nbsp;·&nbsp; [Dashboard](dashboard/README.md) &nbsp;·&nbsp; [Business case](reports/business_case.md) &nbsp;·&nbsp; [Model notebook](notebooks/02_churn_model.ipynb) &nbsp;·&nbsp; [SQL](sql/README.md) &nbsp;·&nbsp; [Methodology](reports/methodology.md)

</div>

<table>
<tr>
<td align="center" width="25%"><h3>85.3%</h3>of all churners were in the top 12.6% of risk scores<br><sub>Backtest, 2,666 customers</sub></td>
<td align="center" width="25%"><h3>98.5%</h3>of the high-risk tier churned, 6.8 times the average rate<br><sub>Backtest</sub></td>
<td align="center" width="25%"><h3>$6,000</h3>per cycle from 200 calls; $9,830 for the whole tier<br><sub>Illustrative assumptions</sub></td>
<td align="center" width="25%"><h3>0.933 F1</h3>on 667 holdout customers, used once after the model was locked<br><sub>Precision 1.000, recall 0.874</sub></td>
</tr>
</table>

<p align="center">
  <img src="docs/assets/dashboard-walkthrough.gif" alt="Walkthrough of the five Power BI dashboard pages">
</p>

<p align="center"><sub>Power BI dashboard: <a href="dashboard/screenshots/01_overview.png">Overview</a> · <a href="dashboard/screenshots/02_risk_drivers.png">Risk drivers</a> · <a href="dashboard/screenshots/03_high_risk_tier.png">High-risk tier</a> · <a href="dashboard/screenshots/04_contact_plans.png">Contact plans</a> · <a href="dashboard/screenshots/05_value_sensitivity.png">Value &amp; sensitivity</a> · <a href="dashboard/TelecomChurnRetention.pdf">PDF</a> · <a href="dashboard">PBIP project</a></sub></p>

## How it works

<p align="center">
  <img src="docs/assets/workflow.svg" alt="Workflow: raw data, Python analysis, machine learning, DuckDB SQL, Power BI, retention decision">
</p>

| Step | Output | Where |
|---|---|---|
| Raw data | BigML's 80/20 split: 2,666 development and 667 holdout customers | [data](data/README.md) |
| Python analysis | Signals associated with churn, with tests and confidence intervals | [notebook 01](notebooks/01_churn_drivers.ipynb) |
| Machine learning | Locked Random Forest, one holdout evaluation, out-of-fold scores for the backtest | [notebook 02](notebooks/02_churn_model.ipynb), [03](notebooks/03_retention_targeting.ipynb) |
| DuckDB SQL | 30 queries, one business question each, checked against pandas | [sql](sql/README.md), [notebook 04](notebooks/04_sql_checks.ipynb) |
| Power BI | Five pages and 59 DAX measures; all 189 dashboard values match SQL | [dashboard](dashboard/README.md) |
| Retention decision | Contact plan, illustrative economics and a pilot design | [business case](reports/business_case.md) |

## The business case

A **backtest** on the 2,666 development customers: each was scored by a cross-validation model trained without them, and the churners on each list are outcomes already in the data.

| Plan | Contacts | Churners reached | Net value, base case (illustrative) |
|---|---|---|---|
| Capacity plan: the 200 highest scores | 200 | 200 | $6,000 |
| Whole high-risk tier (score of 0.50 or more) | 336 | 331 | $9,830 |
| High-risk customers beyond capacity | 136 | 131 | $3,830 |
| Rule list: any of the three signals below | 784 | 339 | $1,270 |

- **The best list ends exactly at the high-risk tier.** A high-risk call is worth about $29 on average; a low-risk call loses about $19, because low-risk customers churn at only 2.4%.
- **The score beats rules built from the same signals:** the rule list reaches as many churners (339) but needs 784 calls instead of 336.
- **The ranking holds across the sensitivity grid** (save rates of 5–50%, $50–500 per save): wherever a campaign pays at all, it pays by calling the high-risk tier. The assumptions decide whether to run it and what it is worth, not whom to call.
- **Capacity trade-off:** 200 calls reach 51.5% of churners. The 136 high-risk customers left over are mostly international plan holders (71%, against 11% of the top 200), a case for a second wave with a different offer.

<p align="center">
  <img src="reports/figures/targeting/04_net_value_by_contacts.png" alt="Net value by number of customers contacted" width="760">
</p>

## Key findings

Observed churn rates among the 2,666 development customers: associations in one snapshot of data, not causes.

| Signal | Customers | Churn rate |
|---|---|---|
| All development customers | 2,666 | 14.6% |
| 4 or more customer service calls | 210 | 52.9% |
| International plan | 270 | 43.7% |
| Period charges of $70 or more | 414 | 41.5% |
| International plan **and** 4+ service calls | 22 | 68.2% |
| Neither an international plan nor 4+ calls | 2,208 | 7.9% |

- **Customer service calls are the strongest single signal:** churn stays at 10–14% for 0–3 calls and jumps to 48% at 4. The 7.9% of customers with 4+ calls account for 28.6% of churners.
- **Churn rises sharply with period charges** (6.0% at $60–69, 35.9% at $70–79, 78.2% at $80 or more). Voice mail plan holders churn less (8.9% against 16.7%). No detectable association with area code, account length or state (24–88 customers per state).

## Model evaluation

| Metric (churn = positive class) | Development, 5-fold cross-validation | Holdout, used once |
|---|---|---|
| Precision | 0.985 | 1.000 (95% CI 0.957–1.000) |
| Recall | 0.853 | 0.874 (95% CI 0.790–0.933) |
| F1 | 0.914 | 0.933 |
| ROC-AUC | 0.921 | 0.932 |
| Accuracy | 0.977 | 0.982 (always predicting "no churn": 85.8%) |

Tuned alternatives scored lower in cross-validation (decision tree F1 0.907, logistic regression F1 0.619): churn here follows thresholds and combinations that one linear boundary cannot represent.

## Recommendations

1. **Rank customers by risk score each cycle and call from the top.** Treat a score of 0.50 or more as the contact pool; at 200 calls per cycle, carry the remaining high-risk customers into a second wave or add capacity.
2. **Do not spend spare capacity on low-risk customers.** Under the base case and the tested sensitivity grid, contacting low-risk customers (2.4% churn) does not generate positive net value.
3. **Run the first cycle as a pilot.** Hold back a random control group inside the high-risk tier, measure the save rate, and scale only if it clears the 10% break-even with margin.
4. **Test the operational signals separately:** escalation at the 4th customer service call, the value of the international plan for light and heavy users, and offers for customers with high period charges, each against a control group.
5. **Re-validate the score on a later period** before using it routinely.

## Methodology

- **Two roles for two files.** Every decision uses the 2,666 development customers and stratified 5-fold cross-validation. The 667 holdout customers were read once, after the model and threshold were locked.
- **Rules fixed in advance:** highest cross-validated F1 for the hyperparameters and the model, highest out-of-fold F1 for the threshold (0.50).
- **Backtest, not forecast:** tiers, contact plans and values use out-of-fold scores on customers whose outcomes are already known.
- **The risk score ranks customers; it is not a calibrated probability.**
- **Checked and reproducible:** notebook 04 checks the SQL layer against pandas (21 checks) and the dashboard against SQL (189 values, within 1e-9). With the pinned versions, `run_all.py` reproduced every committed output byte for byte when last checked on Linux.

Full method, validation and development history: [reports/methodology.md](reports/methodology.md)

## Business assumptions

Every money figure rests on **illustrative business assumptions, not observed in the dataset**:

| Assumption | Base case |
|---|---|
| Contact capacity | 7.5% of customers per cycle: 200 of 2,666 |
| Contact cost | $5 per customer contacted |
| Offer cost | $15, given to everyone contacted |
| Save rate | 25% of contacted customers who would otherwise leave |
| Value of a save | $200 per customer kept |

The 200-call plan breaks even at a 10.0% save rate and the whole high-risk tier at 10.2%. The dashboard's Value & sensitivity page lets the reader change the save rate, offer cost, value of a save and contact cost.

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
├── dashboard/                # Power BI report (PBIP project and PDF), page images and DAX check results
├── reports/
│   ├── business_case.md      # memo to a retention manager
│   ├── methodology.md        # data split, scoring, validation and development history
│   └── figures/              # charts saved by the notebooks
├── docs/                     # one-page project website, its data file and the images used in this README
├── run_all.py                # re-runs every notebook in order, then rebuilds the website's data file
└── requirements.txt          # pinned package versions
```

## How to reproduce

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python run_all.py
```

`run_all.py` re-runs the four notebooks in order from the raw files: it rebuilds the model, the processed data and the figures, and notebook 04 re-runs every SQL and dashboard check. It then rebuilds `docs/assets/data/backtest.json`, the website's data file, from the processed data. A full run takes under two minutes.

The dashboard is provided as an editable Power BI project (`dashboard/TelecomChurnRetention.pbip`) and as a rendered PDF (`dashboard/TelecomChurnRetention.pdf`). To open the project, open the `.pbip` file in Power BI Desktop, point the `ProjectFolder` parameter to your copy of the repository (Transform data → Edit parameters) and refresh.

## Data and licence

The public BigML 80/20 split of a widely used, artificial telecom churn dataset: 2,666 development and 667 holdout customers. Source, licence notes and data dictionary: [data/README.md](data/README.md). Code and written analysis are under the [MIT licence](LICENSE); the data files are not.
