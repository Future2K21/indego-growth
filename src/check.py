"""After all three runs, check every output cell and reconcile station changes."""
from pathlib import Path
import pandas as pd

results = Path("results")
for name in ["quarterly", "jan_sep", "stations", "cohorts"]:
    reference = pd.read_csv(results / "python" / (name + ".csv"))
    for folder in ["sql", "r"]:
        other = pd.read_csv(results / folder / (name + ".csv"))
        pd.testing.assert_frame_equal(reference, other, check_dtype=False, check_exact=True)
    print(name, len(reference), "rows match in all three languages")

q = pd.read_csv(results / "python/quarterly.csv", index_col="period")
c = pd.read_csv(results / "python/cohorts.csv", index_col="cohort")
assert (q.electric_minutes + q.standard_minutes == q.minutes).all()
assert (q.capped_minutes <= q.minutes).all()
assert c.prior_minutes.sum() == q.loc["2025Q3", "minutes"]
assert c.current_minutes.sum() == q.loc["2026Q3", "minutes"]
assert c.change.sum() == q.loc["2026Q3", "minutes"] - q.loc["2025Q3", "minutes"]
print("Bike types and station changes reconcile to quarterly totals.")
