# Data

## Files

| File | Rows | Role |
|---|---|---|
| `raw/churn-bigml-80.csv` | 2,666 | Development data. Every exploration result, model choice, cut-off, targeting rule and business-case figure comes from this file. |
| `raw/churn-bigml-20.csv` | 667 | Holdout data, used for the locked model's final evaluation. Holdout results were also visible in earlier development runs (see the development history in `reports/methodology.md`). |
| `processed/holdout_predictions.csv` | 667 | The locked model's risk scores and predictions for the holdout customers: the final evaluation (written by `notebooks/02_churn_model.ipynb`). |
| `processed/backtest_scores.csv` | 2,666 | Development customers only: out-of-fold risk score, risk tier and contact rank, the inputs of the business-case backtest (written by `notebooks/03_retention_targeting.ipynb`). |
| `processed/customers.csv` | 3,333 | Customer table for SQL and the dashboard, with a `dataset` column: raw fields, readable names and analysis bands (written by `notebooks/03_retention_targeting.ipynb`). The analysis uses its development rows. |

The two raw files are included unchanged. SHA-256 checksums:

```
b8bbd0099748ba3b0f337538cfa5997b5255bdc23c35144ffabba3cafb192550  raw/churn-bigml-80.csv
c73bb8e7a47c8fced62ddef54741bbbc4005243fb40a65996360337844fd17f7  raw/churn-bigml-20.csv
```

## Source and license

- The data is the telecom churn dataset that originated with the MLC++ machine-learning library (Silicon Graphics). The R packages that redistribute it ([C50](https://www.rdocumentation.org/packages/C50/versions/0.1.2/topics/churn), [modeldata](https://search.r-project.org/CRAN/refmans/modeldata/html/mlc_churn.html)) describe it as artificial data "based on claims similar to real world".
- The two files are BigML's 80/20 split of that dataset, originally published at `https://bml-data.s3.amazonaws.com/churn-bigml-80.csv` and `https://bml-data.s3.amazonaws.com/churn-bigml-20.csv`. Those addresses were not reachable when last checked (December 2026). The files are included here unchanged, with the checksums above. Some redistributions label it "Orange Telecom's Churn Dataset", but the original documentation does not tie it to any real operator.
- No explicit license is published with these files. They are included only so the analysis can be reproduced. Check the source's terms before reusing them. The MIT License in this repository covers the code and written analysis, not the data.

## What the data is

One row per customer, 20 columns, no customer identifiers, no dates. Both files have no missing values and no duplicate rows. Churn: 388 of 2,666 development customers (14.6%), 95 of 667 holdout customers (14.2%).

| Column | Type | Notes |
|---|---|---|
| `State` | text | 51 two-letter codes (50 states and DC) |
| `Account length` | integer | 1–243 (the unit is not documented) |
| `Area code` | integer | Only 408, 415 and 510 appear, for customers in every state, so it is not a usable location field |
| `International plan`, `Voice mail plan` | Yes / No | Plan flags |
| `Number vmail messages` | integer | Voice mail messages |
| `Total day/eve/night/intl minutes` | decimal | Usage minutes by time band |
| `Total day/eve/night/intl calls` | integer | Number of calls by time band |
| `Total day/eve/night/intl charge` | decimal | Charges by time band. Each is a fixed per-minute rate times minutes (about $0.17 day, $0.085 evening, $0.045 night, $0.27 international), so charges repeat the minutes information |
| `Customer service calls` | integer | 0–9 calls to customer service |
| `Churn` | True / False | Whether the customer left |

The source does not say which billing period the usage and charges cover. This project calls them "period charges" and never treats them as customer lifetime value.

## Processed tables

Both tables share `customer_id` (`C0001`–`C2666` development, `C2667`–`C3333` holdout, in file order).

`backtest_scores.csv` (one row per development customer)

| Column | Meaning |
|---|---|
| `cv_fold` | 1–5: the cross-validation fold the customer belongs to. The customer is scored by the locked specification trained on the other four folds, which do not include them |
| `risk_score` | Out-of-fold Random Forest score, 0–1. It ranks customers and is not a calibrated probability |
| `risk_tier` | `High risk` (score 0.50 or more, the locked threshold) or `Low risk` |
| `contact_rank` | 1 = highest score among the 2,666 development customers, with ties broken by `customer_id` |
| `contact_percentile` | 1–100, where percentile 1 is the top 1% of scores |

The holdout customers have no row here: their scores come from the locked model, a different model, and stay in `holdout_predictions.csv`, so the two sets of scores are never ranked together.

`customers.csv` holds the raw fields in snake_case plus `state_name`, totals across time bands (`total_minutes`, `total_calls`, `total_charge`), the analysis bands used in the dashboard (`service_calls_group`, `service_calls_risk`, `total_charge_band`, `day_minutes_band`), `churned` (1/0) and `churn_status` (`Churned` / `Retained`).

## Limitations that shape the analysis

- **Artificial data.** Patterns are cleaner than in real customer data, which flatters model accuracy.
- **No time dimension.** Usage, service calls and churn status come from the same snapshot, so the data cannot show that the risk score predicts *future* churn. The score identifies customers who look like the customers who churned.
- **No intervention data.** Nothing in the data shows whether contacting a customer changes the outcome. Any retention value in this project rests on labeled assumptions.
