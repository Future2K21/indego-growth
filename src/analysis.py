"""Run from the project folder with python src/analysis.py."""
from pathlib import Path
import pandas as pd

out = Path("results/python")
out.mkdir(parents=True, exist_ok=True)
data = pd.read_csv("data/rides.csv")
rides = data[data.start_station != 3000].copy()  # Exclude the virtual station.
rides["electric_minutes"] = rides.minutes.where(rides.bike_type == "electric", 0)

# 1. Compare the same quarter each year to account for seasonal riding patterns.
q = rides.groupby("period").agg(
    trips=("trips", "sum"), minutes=("minutes", "sum"),
    stations=("start_station", "nunique"), capped_minutes=("capped_minutes", "sum"),
    electric_minutes=("electric_minutes", "sum")
)
q["standard_minutes"] = q.minutes - q.electric_minutes
q["avg_minutes"] = q.minutes / q.trips
q["minutes_per_station"] = q.minutes / q.stations
assert q.index.tolist() == list(pd.period_range(q.index[0], q.index[-1], freq="Q").astype(str))
for metric in ["minutes", "trips", "avg_minutes", "stations", "minutes_per_station", "capped_minutes"]:
    q[metric + "_yoy_pct"] = 100 * (q[metric] / q[metric].shift(4) - 1)
q["minutes_per_station"] = q.minutes_per_station.round(1)
q.round(2).to_csv(out / "quarterly.csv")

# 2. Compare January through September in each year. Sum before calculating growth.
jan_sep = q[~q.index.str.endswith("Q4")]
ytd = jan_sep.groupby(jan_sep.index.str[:4])[["trips", "minutes"]].sum()
ytd.index.name = "year"
ytd["minutes_yoy_pct"] = 100 * (ytd.minutes / ytd.minutes.shift() - 1)
ytd.round(2).to_csv(out / "jan_sep.csv")

# 3. Match by station ID. A missing ID may reflect a closure or a move.
previous, current = "2025Q3", "2026Q3"
sample = rides[rides.period.isin([previous, current])]
sites = sample.pivot_table(index=["start_station", "station_name"], columns="period",
                           values="minutes", aggfunc="sum", fill_value=0).reset_index()
sites = sites.rename(columns={previous: "prior_minutes", current: "current_minutes"})
sites["change"] = sites.current_minutes - sites.prior_minutes
sites["cohort"] = "Both"
sites.loc[sites.prior_minutes == 0, "cohort"] = "Current only"
sites.loc[sites.current_minutes == 0, "cohort"] = "Prior only"
sites.sort_values(["change", "start_station"], ascending=[False, True]).to_csv(out / "stations.csv", index=False)
cohorts = sites.groupby("cohort").agg(stations=("start_station", "size"),
    prior_minutes=("prior_minutes", "sum"), current_minutes=("current_minutes", "sum"),
    change=("change", "sum"))
cohorts.to_csv(out / "cohorts.csv")
print(ytd.round(2))
print(cohorts)
