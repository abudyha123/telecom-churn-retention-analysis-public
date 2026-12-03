# Memo: targeting the next retention cycle

**To:** Retention manager
**From:** Abudy Hamawy, customer analytics
**Date:** December 2026
**Basis:** a backtest on 2,666 development customers, each scored by a cross-validation model that was not trained on them. The 667 holdout customers were used for the locked model's final evaluation. Holdout results had also been visible in earlier development runs (see the development history in [methodology.md](methodology.md)). Every dollar figure rests on illustrative business assumptions that are not observed in the data.

## Situation

About one customer in seven churned (14.6% of the 2,666 development customers). The retention team can contact only part of the base each cycle. This memo assumes 7.5% of customers, or 200 calls. The questions are who to call first, how many to call and whether a campaign is likely to pay for itself.

## Findings

- **Churn is concentrated.** The 336 customers with the highest risk scores (12.6% of the base) held 85.3% of all churners, and 98.5% of them churned. The remaining 2,330 customers churned at 2.4%.
- **A few signals stand behind the score.** Customers with 4 or more customer service calls churned at 52.9%, international plan holders at 43.7%, and customers with period charges of $70 or more at 41.5%, against 14.6% overall. Customers with both an international plan and 4+ calls churned at 68.2%. These are associations in the data, not proven causes.
- **The score beats simple rules.** Calling everyone with any of these three signals means 784 calls to reach 339 churners. The risk score reaches 331 churners with 336 calls.
- **The model held up on customers it was not trained on.** In its final evaluation on 667 holdout customers, it flagged 83, all of whom churned, and found 87% of the churners.

## Recommended targeting approach

1. Score active customers at the start of each cycle and call in order of risk score, highest first.
2. Treat a score of 0.50 or more as the contact pool (the high-risk tier).
3. Do not fill spare capacity with low-risk customers. Under the base case and the tested sensitivity grid, contacting low-risk customers (2.4% churn) does not generate positive net value.
4. Run the first cycle as a controlled pilot before committing a budget.

## Capacity trade-off

| Plan | Calls | Churners reached (backtest) | Estimated net value, base case (illustrative) |
|---|---|---|---|
| Capacity plan: the 200 highest scores | 200 | 200 | $6,000 |
| Whole high-risk tier | 336 | 331 | $9,830 |
| Difference: high-risk customers beyond capacity | 136 | 131 | $3,830 |

At 200 calls per cycle, the team reaches about half of all churners (51.5%), and every customer on that list churned in the backtest. The 136 high-risk customers beyond capacity are worth about $3,830 per cycle in the base case, roughly $28 per call, which makes the case for a second wave or temporary extra capacity. They differ from the top 200: 71% hold the international plan, against 11% of the customers within capacity, so a second wave may need a different offer.

## Illustrative economics

**Assumptions, not observed in the data:** $5 per call, a $15 retention offer given to everyone contacted, a 25% save rate among contacted customers who would otherwise leave, and $200 of value per retained customer.

- Estimated net value of a list = churners on the list × save rate × value per retained customer − calls × ($5 + $15).
- An average high-risk call is worth about +$29, while a low-risk call loses about $19.
- **Break-even save rate:** 10.0% for the 200-call plan and 10.2% for the whole tier. Below about 10%, the campaign loses money at these costs.
- **Sensitivity:** at $20 per call, across save rates of 5–50% and values of $50–500 per retained customer, any campaign that pays off does so by calling the high-risk tier. A low-risk call would need save rate × value per retained customer above $818, which no tested combination reaches. Within this grid, the assumptions decide whether to run the campaign and what it is worth, not who to call.

## How to test this in practice

- **Design:** at the start of a cycle, score active customers. Randomly hold back a control group inside the high-risk tier (for example one customer in four) and call the rest in score order, up to capacity.
- **Measure:** compare churn over the following period in the called and control groups. The relative reduction in churn is the save rate, and offer take-up and handling time give the real cost per call.
- **Decide:** scale up if the measured save rate is clearly above the 10% break-even. Otherwise, revise the offer or stop. Use the control group to confirm that the high-risk tier still churns far more than the rest.
- **Monitor:** the churn rate in each tier, the share of churners the tier captures, offer cost, and complaints or opt-outs from called customers.

## Risks and limitations

- **Artificial benchmark data:** patterns are cleaner than in real customer data, so expect weaker separation between tiers in practice.
- **No time dimension:** the data cannot show that the score flags churn in advance, and some service calls may be made by customers who are already leaving.
- **Unknown save rate and value:** every dollar figure is illustrative until the pilot measures them.
- **Offers to customers who would have stayed:** their cost is included, but repeated offers may teach customers to threaten to leave.
- **Small samples:** with 388 development churners and 95 holdout churners, rates could shift by a few points on new data.
- **Holdout seen during development:** the final evaluation is not a fully independent test.
- **The risk score ranks customers.** It is not a probability of churning.

Supporting analysis: [notebooks/03_retention_targeting.ipynb](../notebooks/03_retention_targeting.ipynb) · Method and validation: [methodology.md](methodology.md) · Dashboard: [dashboard/README.md](../dashboard/README.md)
