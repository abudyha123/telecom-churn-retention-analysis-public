<div align="center">

# Telecom Churn & Customer Retention Analytics

A portfolio project by **Abudy Hamawy**

**A retention team can only call a small share of its customers each cycle. Who should it call first, how many should it call, and will the campaign pay for itself?**

An end-to-end analysis of 3,333 customers in a public, artificial telecom dataset: churn drivers in Python, a locked Random Forest risk score, a DuckDB SQL layer and a Power BI dashboard that turn the ranking into a contact plan.

[Website](https://abudyha123.github.io/telecom-churn-retention-analysis-public/) &nbsp;·&nbsp; [Dashboard](dashboard/README.md) &nbsp;·&nbsp; [Business case](reports/business_case.md) &nbsp;·&nbsp; [Model notebook](notebooks/02_churn_model.ipynb) &nbsp;·&nbsp; [SQL](sql/README.md) &nbsp;·&nbsp; [Methodology](reports/methodology.md)

</div>

<table>
<tr>
<td align="center" width="25%"><h3>85.3%</h3>of all churners were in the top 12.6% of risk scores<br><sub>Backtest, 2,666 customers</sub></td>
<td align="center" width="25%"><h3>98.5%</h3>of the high-risk tier churned, 6.8 times the average rate<br><sub>Backtest</sub></td>
<td align="center" width="25%"><h3>$6,000</h3>estimated net value per cycle from 200 calls, or $9,830 for the whole tier<br><sub>Illustrative assumptions</sub></td>
<td align="center" width="25%"><h3>0.933 F1</h3>in the locked model's final evaluation on 667 holdout customers<br><sub>Precision 1.000, recall 0.874</sub></td>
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
| Machine learning | Locked Random Forest, final holdout evaluation and out-of-fold scores for the backtest | [notebook 02](notebooks/02_churn_model.ipynb), [03](notebooks/03_retention_targeting.ipynb) |
| DuckDB SQL | 30 queries, one business question each, checked against pandas | [sql](sql/README.md), [notebook 04](notebooks/04_sql_checks.ipynb) |
| Power BI | Five pages and 59 DAX measures, with all 189 dashboard values matching SQL | [dashboard](dashboard/README.md) |
| Retention decision | Contact plan, illustrative economics and a pilot design | [business case](reports/business_case.md) |

## The business case

The plans below are a **backtest** on the 2,666 development customers. Each was scored by a cross-validation model trained without them, so the churners on each list are outcomes already in the data. Dollar values use the illustrative base case.

| Plan | Contacts | Churners reached | Estimated net value, base case |
|---|---|---|---|
| Capacity plan: the 200 highest scores | 200 | 200 | $6,000 |
| Whole high-risk tier (score of 0.50 or more) | 336 | 331 | $9,830 |
| High-risk customers beyond capacity | 136 | 131 | $3,830 |
| Rule list: any of the three signals below | 784 | 339 | $1,270 |

- **The best list ends exactly at the high-risk tier.** On average, a high-risk call is worth about $29 and a low-risk call loses about $19, because low-risk customers churn at only 2.4%.
- **The score beats rules built from the same signals:** the rule list reaches as many churners (339) but needs 784 calls instead of 336.
- **The ranking holds across the tested sensitivity grid** of save rates from 5% to 50% and $50–500 per retained customer, at $20 per call. Wherever a campaign pays off in that grid, it does so by calling the high-risk tier, so the assumptions decide whether to run it and what it is worth, not who to call.
- **Capacity trade-off:** 200 calls reach 51.5% of churners. The 136 high-risk customers left over are mostly international plan holders (71%, against 11% of the top 200), which supports a second wave with a different offer.

<p align="center">
  <img src="reports/figures/targeting/04_net_value_by_contacts.png" alt="Estimated net value by number of customers contacted" width="760">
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
- **Churn rises sharply with period charges:** 6.0% at $60–69, 35.9% at $70–79 and 78.2% at $80 or more. Voice mail plan holders churn less, at 8.9% against 16.7%. Area code, account length and state show no detectable association, with only 24–88 customers per state.

## Model evaluation

| Metric (churn = positive class) | Development, 5-fold cross-validation | Holdout, final evaluation |
|---|---|---|
| Precision | 0.985 | 1.000 (95% CI 0.957–1.000) |
| Recall | 0.853 | 0.874 (95% CI 0.790–0.933) |
| F1 | 0.914 | 0.933 |
| ROC-AUC | 0.921 | 0.932 |
| Accuracy | 0.977 | 0.982 (always predicting "no churn": 85.8%) |

Tuned alternatives scored lower in cross-validation (decision tree F1 0.907, logistic regression F1 0.619). This suggests that churn here follows thresholds and combinations that a single linear boundary does not capture well.

## Recommendations

1. **Rank customers by risk score each cycle and call from the top.** Treat a score of 0.50 or more as the contact pool. At 200 calls per cycle, carry the remaining high-risk customers into a second wave or add capacity.
2. **Do not spend spare capacity on low-risk customers.** Under the base case and the tested sensitivity grid, contacting low-risk customers (2.4% churn) does not generate positive net value.
3. **Run the first cycle as a pilot.** Hold back a random control group inside the high-risk tier, measure the save rate and scale up only if it is clearly above the 10% break-even.
4. **Test the operational signals separately:** escalation at the 4th customer service call, the value of the international plan for light and heavy users, and offers for customers with high period charges, each against a control group.
5. **Re-validate the score on a later period** before using it routinely.

## Methodology

- **Two roles for two files.** In the final workflow, every decision uses the 2,666 development customers and stratified 5-fold cross-validation. The model and threshold are locked before the model is evaluated on the 667 holdout customers.
- **Selection rules:** highest cross-validated F1 for the hyperparameters and the model, highest out-of-fold F1 for the threshold (0.50).
- **Development history:** holdout results were visible in earlier development runs, and the threshold search range was widened after they had been seen. The selected threshold stayed at 0.50. The holdout result is therefore a final check, not a fully independent test. The [methodology appendix](reports/methodology.md#appendix-development-history) documents this history.
- **Backtest, not forecast:** tiers, contact plans and values use out-of-fold scores on customers whose outcomes are already known.
- **The risk score ranks customers.** It is not a calibrated probability.
- **Checked and reproducible:** notebook 04 checks the SQL layer against pandas (21 checks) and the dashboard against SQL (189 values, within 1e-9). With the pinned versions, `run_all.py` reproduced every committed output byte for byte when last checked on Linux.

Full method, validation and development history: [reports/methodology.md](reports/methodology.md)

## Business assumptions

Every dollar figure rests on **illustrative business assumptions, not observed in the dataset**:

| Assumption | Base case |
|---|---|
| Contact capacity | 7.5% of customers per cycle: 200 of 2,666 |
| Contact cost | $5 per customer contacted |
| Offer cost | $15, given to everyone contacted |
| Save rate | 25% of contacted customers who would otherwise leave |
| Value per retained customer | $200 |

The 200-call plan breaks even at a 10.0% save rate and the whole high-risk tier at 10.2%. The dashboard's Value & sensitivity page lets the reader change the save rate, offer cost, value per retained customer and contact cost.

## Limitations

- **Artificial benchmark data:** patterns are cleaner than real customer data, which flatters both the model and the separation between tiers.
- **One snapshot, no dates:** the score identifies customers who resemble those who churned. The data cannot show that it flags churn in advance, and some service calls may happen while customers are already leaving.
- **No intervention data:** the save rate and the value per retained customer are assumptions, so every dollar figure is illustrative until a pilot measures them.
- **Small samples:** with 388 development churners and 95 holdout churners, results could shift by a few points on new data.
- **Holdout seen during development:** the final evaluation is not a fully independent test (see the development history above).

## Tech stack

- **Python 3.13:** pandas, NumPy, SciPy, scikit-learn, matplotlib, seaborn and Jupyter
- **DuckDB SQL:** the query and check layer
- **Power BI Desktop:** a PBIP project with a TMDL semantic model, DAX measures and a PBIR report
- **HTML, CSS and JavaScript:** the project website and its interactive explorer
- **Google Stitch:** an AI-assisted UI/UX design tool, used for the website's redesign concept

## How this project was built

The project was developed with AI assistance from Anthropic's Claude for code, analysis and documentation. Abudy Hamawy set the project direction, made the portfolio and presentation decisions, reviewed the outputs, gave feedback and checked the user-facing experience.

## Repository structure

```
├── data/
│   ├── raw/                  # original BigML files, unchanged (source and license notes in data/README.md)
│   └── processed/            # scores and customer table written by the notebooks
├── notebooks/
│   ├── 01_churn_drivers.ipynb        # signals associated with churn (development data only)
│   ├── 02_churn_model.ipynb          # model selection, lock and final holdout evaluation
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

## Data and license

The public BigML 80/20 split of a widely used, artificial telecom churn dataset: 2,666 development and 667 holdout customers. Source, license notes and data dictionary: [data/README.md](data/README.md). Code and written analysis are under the [MIT License](LICENSE). The data files are not.

## Author

**Abudy Hamawy**, BSc Information Systems student

[GitHub](https://github.com/abudyha123) | [LinkedIn](https://www.linkedin.com/in/abudy-hamawy-777283300/)
