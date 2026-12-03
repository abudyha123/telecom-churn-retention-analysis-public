"""Build the website's data file, docs/assets/data/backtest.json, from the processed outputs.

Usage:  python docs/build_site_data.py   (run_all.py runs it after the notebooks)

The file holds the 2,666 development customers in contact-rank order (out-of-fold risk score, highest
first; ties broken by customer_id), with whether each customer churned and the four group flags the
website compares. The website's explorer and impact calculator compute every figure they show from
this file in the browser. Holdout customers are not included.
"""
import json
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "assets" / "data" / "backtest.json"
DECIMALS = 6  # keeps every customer on the same side of each threshold the site offers (0.20 to 0.80 in steps of 0.01)


def flags(mask):
    return "".join(np.where(np.asarray(mask), "1", "0"))


def main():
    scores = pd.read_csv(ROOT / "data" / "processed" / "backtest_scores.csv")
    customers = pd.read_csv(ROOT / "data" / "processed" / "customers.csv")
    lock = json.loads((ROOT / "models" / "churn_model_lock.json").read_text())

    dev = scores.merge(customers[customers["dataset"] == "Development"], on="customer_id",
                       how="inner", validate="one_to_one")
    dev = dev.sort_values("contact_rank").reset_index(drop=True)
    assert len(dev) == len(scores), "every scored customer is a development customer"
    assert (dev["contact_rank"].to_numpy() == np.arange(1, len(dev) + 1)).all(), "contact ranks run 1..n"
    same_order = dev.sort_values(["risk_score", "customer_id"], ascending=[False, True])
    assert (same_order["customer_id"].to_numpy() == dev["customer_id"].to_numpy()).all(), "contact order"

    score = dev["risk_score"].to_numpy()
    rounded = np.round(score, DECIMALS)
    assert (np.diff(rounded) <= 0).all(), "rounded scores keep the contact order"
    for k in range(20, 81):
        assert ((rounded >= k / 100) == (score >= k / 100)).all(), f"rounding moves a customer across {k / 100:.2f}"

    data = {
        "description": "Development customers in contact-rank order (out-of-fold risk score, highest first; "
                       "ties broken by customer_id). Holdout customers are not included.",
        "sources": ["data/processed/backtest_scores.csv", "data/processed/customers.csv",
                    "models/churn_model_lock.json"],
        "built_by": "docs/build_site_data.py",
        "customers": int(len(dev)),
        "locked_threshold": lock["threshold"],
        "fields": {
            "risk_score": f"out-of-fold Random Forest risk score, rounded to {DECIMALS} decimals; it ranks "
                          "customers and is not a calibrated probability",
            "churned": "1 = the customer churned",
            "international_plan": "1 = has the international plan",
            "voice_mail_plan": "1 = has the voice mail plan",
            "service_calls_4_plus": "1 = 4 or more customer service calls",
            "period_charges_70_plus": "1 = period charges (day, evening, night and international) of $70 or more",
        },
        "risk_score": [float(v) for v in rounded],
        "churned": flags(dev["churned"] == 1),
        "international_plan": flags(dev["international_plan"] == "Yes"),
        "voice_mail_plan": flags(dev["voice_mail_plan"] == "Yes"),
        "service_calls_4_plus": flags(dev["customer_service_calls"] >= 4),
        "period_charges_70_plus": flags(dev["total_charge"] >= 70),
    }

    # one key per line keeps the file readable and its diffs small
    lines = [f"  {json.dumps(key)}: {json.dumps(value, separators=(',', ':'))}" for key, value in data.items()]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(dev):,} development customers, "
          f"{int(dev['churned'].sum()):,} churners, {OUT.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
