# Methodology

## In brief

- In the final workflow, every analysis and decision uses the development file (2,666 customers), and the holdout file (667 customers) is used for the locked model's final evaluation. Holdout results were visible in earlier development runs (see the appendix).
- The business case (risk tiers, gains and lift, contact-list size, expected value and sensitivity) is a backtest on the development customers, each scored by a model trained without them (out-of-fold scores).
- Development and holdout scores come from different models, so they are never ranked together in one list.
- The risk score ranks customers. It is not a probability.
- Dollar figures rest on illustrative business assumptions, not observed in the dataset.
- The data is artificial and a single snapshot with no dates.

## 1. Data split and leakage controls

- **Two files, two roles.** The BigML split gives 2,666 development and 667 holdout customers with similar churn (14.6% and 14.2%).
- **Development only.** The driver analysis, feature choices, preprocessing, model comparison, tuning, threshold and the whole business case use the development file, validated with stratified 5-fold cross-validation. Scaling is fitted inside each training fold (a scikit-learn pipeline), so no fold sees statistics from the customers it is scored on. The SQL queries and the dashboard follow the same rule.
- **Selection rules.** Hyperparameters and model: highest mean cross-validated F1, with ties going to the simpler model. Threshold: highest out-of-fold F1 from 0.05 to 0.95, with ties going to the value closest to 0.50. The final workflow states these rules before it computes any results. During development, the threshold range was widened from 0.20–0.50 after holdout results had been seen (see the appendix).
- **Lock before the holdout.** In the final workflow, the fitted model, its settings, the threshold and the development file's checksum are written to `models/` before the holdout file is opened, and a code guard checks that the holdout was not loaded earlier in the run. The locked model is then evaluated on the holdout, and nothing was changed after that evaluation.

## 2. Two sets of scores, two roles

**Business-case backtest: out-of-fold scores for the development customers.** Every development customer is scored by a model trained without that customer: 5-fold out-of-fold predictions with the locked specification. They reproduce the cross-validated metrics recorded in the lock file exactly (F1 0.914), which confirms that they come from the locked specification. The final model cannot be used here, because it was trained on these customers. On its own training customers it flags 363 and every one of them churned, against 336 flagged and 331 churned out of fold. That in-sample list looks perfect only because the model has seen the outcomes.

**Final evaluation: the locked model's scores for the holdout customers.** Notebook 02 scores the 667 holdout customers with the locked model: 83 flagged (12.4%), all of whom churned (precision 1.000), and 83 of the 95 holdout churners caught (recall 0.874). Notebook 03 and the dashboard restate this evaluation by tier. In the final workflow, no threshold, list size or business assumption is set or changed with holdout outcomes.

**Why the two are not combined.** The locked model was trained on all 2,666 development customers and each cross-validation model on about 2,133, so a single ranking of all 3,333 customers would mix scores from two procedures. Ranking the holdout with the cross-validation models instead would avoid leakage, but list sizes and values computed on that ranking would still use holdout outcomes. Cross-validating over all 3,333 customers would train on holdout outcomes and change the development scores every decision was made on.

**No operational list from this snapshot.** In operation, the locked model would score the active customer base at the start of each cycle. Here every customer's outcome is already known, and the locked model's scores for development customers are in-sample, so a list ranked by them would only replay known outcomes. The backtest stands in for what such a list would have achieved.

Decisions use the tier and the rank, not exact score values.

## 3. What the risk score means

- **Not a probability.** The Random Forest was trained with balanced class weights, which up-weight churners and push scores up. The score ranks customers but is not a calibrated probability, so it is named `risk_score`, and every rate quoted is an observed churn rate within a group.
- **Not a forecast.** The data has no dates. The score identifies customers who resemble the customers who churned. The data cannot show that it flags churn before it happens. Some inputs, such as customer service calls, may be recorded while a customer is already leaving.

## 4. Tiers, capacity and value (backtest on development customers)

**Tiers.** Development customers were grouped into score bands of 0.1. Every band below 0.5 has 6.7% churn or less, and every band from 0.5 up has 85.7% or more. That gives two tiers: *High risk* (score 0.50 or more, the locked threshold) and *Low risk*.
- High risk: 336 customers (12.6%) with a churn rate of 98.5%. The tier holds 85.3% of churners.
- Low risk: 2,330 customers with a churn rate of 2.4%.
- A middle tier was tested and rejected: scores of 0.30–0.49 churned at 4.2% (95% CI 1.2–10.4%).
- Rule-based watch lists inside the low tier were also rejected: their churn was 1.3–2.4%.
- The cut-off matches the model's F1 threshold only because the scores split into two clear groups. For targeting it is justified by capacity and value, not by F1.

**Capacity.** The retention team is assumed to contact 7.5% of customers per cycle: 200 of the 2,666 development customers.

| List (base-case assumptions) | Contacts | Churners on the list | Net value |
|---|---|---|---|
| Best list within capacity: the 200 highest scores | 200 | 200 | $6,000 |
| Unconstrained optimum: the whole high-risk tier | 336 | 331 | $9,830 |
| High-risk customers beyond capacity | 136 | 131 | $3,830 |

At the base case, the net value curve peaks at exactly 336 contacts. Each further contact reaches a low-risk customer and loses money.

**Value.** Estimated net value of a list = churners on the list × save rate × value per retained customer − contacts × (contact cost + offer cost).
- **The inputs are illustrative business assumptions, not observed in the dataset:** 7.5% capacity, $5 contact cost, $15 offer, 25% save rate and $200 per retained customer. Everyone contacted is assumed to take the offer.
- **Not modeled:**
  - offers changing the behavior of customers who were staying anyway
  - churn caused by the contact
  - save rates that differ between tiers
- **Backtest:** churners on a list are observed outcomes, so list values are a backtest, not a forecast.
- **Sensitivity:** break-even lines and a grid over the save rate and the value per retained customer (notebook 03), and a grid over the save rate and the offer cost for the 200-contact plan (dashboard). Contacting the high-risk tier breaks even at a 10.2% save rate.

## 5. Uncertainty

- **Confidence intervals:** exact (Clopper-Pearson) 95% intervals for key driver rates (notebook 01), holdout recall and precision (notebook 02), and tier and capacity-list rates (notebook 03).
- **States:** each state's churn rate is compared with the average development churn rate in standard errors.
  - 3 of 51 states fall outside the 95% range, where about 2.6 would by chance.
  - None stays outside once 51 comparisons are allowed for.
  - An exact binomial test flags 2 states at the 5% level, against 2.6 expected by chance.
  - So state is not used for targeting.

## 6. Checks

- Notebook 03 asserts that the out-of-fold scores reproduce the locked metrics and that the locked model's holdout scores match notebook 02.
- Notebook 04 runs all 30 SQL queries and compares each analysis query with an independent pandas calculation (21 checks). It then recomputes every figure the Power BI dashboard shows (`sql/06_dashboard_checks.sql`) and compares it with the dashboard's own DAX results: 189 values in 7 checks, all equal to within 1e-9.
- `python run_all.py` reruns everything from the raw files, with exact package versions pinned in `requirements.txt`. A full rerun from a clean copy reproduced every committed output byte for byte (model, lock file, processed data, figures, notebooks and check results) on Linux with Python 3.13.

## 7. Limitations

- **Artificial data:** patterns are cleaner than real customer data, which flatters both the model results and the separation between tiers.
- **No time dimension:** see section 3.
- **No intervention data:** the save rate and the value per retained customer are unknown. A pilot with a random control group inside the high-risk tier is needed to measure them.
- **Small samples:** the backtest rests on 388 development churners and the holdout on 95, so the intervals are wide (holdout recall 95% CI 79–93%).
- **Holdout not fully independent:** holdout results were visible during earlier development runs, and the threshold search range was widened after that (the threshold stayed at 0.50). The final evaluation is therefore not a fully independent test, and later checks on the holdout confirm consistency rather than adding new evidence.

## Appendix: development history

The analysis was first built in a different repository and later restructured into this one. For transparency:

- The first data profile, before the modeling workflow was fixed, read the holdout file's size, missing values and churn rate.
- During development, the model notebook was run several times, so holdout results were visible. After they had been seen, the threshold search range was widened from 0.20–0.50 to 0.05–0.95, because the best threshold sat at the edge of the narrower range. The selected threshold did not change (0.50).
- The final workflow reproduces the same model, threshold and results: rules stated in advance, the lock written before the holdout is opened, and a code guard.
- The restructuring did not re-tune anything. The locked model file, its settings and its results are unchanged.
- When the notebooks were rewritten for presentation, the computations were kept: the model file, lock file and holdout predictions were reproduced byte for byte. One correction was made in the driver analysis (notebook 01): period charges are now rounded to cents before they are grouped into bands. Floating-point summation had placed one customer with exactly $50.00 in the band below. The bands now match the SQL layer and the dashboard (488 customers at $0–49 with 11.7% churn, and 900 at $50–59 with 11.9%). No other result changed.
- An earlier version of the dashboard ranked all 3,333 customers in one list (development out-of-fold scores together with holdout scores) and headlined that ranking (419 high-risk customers, $12,320 at the base case). It was replaced by the development backtest above, because a combined ranking mixes two scoring procedures and uses holdout outcomes in list-size and value figures. The development scores, tiers and model did not change.
