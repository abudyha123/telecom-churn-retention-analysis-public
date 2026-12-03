"""Re-run every notebook in order from the repository root and save the outputs in place,
then rebuild the website's data file (docs/assets/data/backtest.json) from the processed data.

Usage:  python run_all.py
"""
import runpy
from pathlib import Path

import nbformat
from nbclient import NotebookClient

ROOT = Path(__file__).resolve().parent
NOTEBOOKS = [
    "notebooks/01_churn_drivers.ipynb",
    "notebooks/02_churn_model.ipynb",
    "notebooks/03_retention_targeting.ipynb",
    "notebooks/04_sql_checks.ipynb",
]

# record_timing=False and coalesce_streams=True keep the saved notebooks identical from run to run
for relative in NOTEBOOKS:
    path = ROOT / relative
    if not path.exists():
        print(f"skipped (not found): {relative}")
        continue
    notebook = nbformat.read(path, as_version=4)
    NotebookClient(notebook, timeout=1200, kernel_name="python3", record_timing=False, coalesce_streams=True, resources={"metadata": {"path": str(ROOT)}}).execute()
    nbformat.write(notebook, path)
    print(f"executed: {relative}")

# The website's data file is built from the processed outputs the notebooks just wrote
runpy.run_path(str(ROOT / "docs" / "build_site_data.py"), run_name="__main__")
