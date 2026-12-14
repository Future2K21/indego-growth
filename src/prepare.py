"""Optional refresh of the small input table from Indego's public files."""
from pathlib import Path
from urllib.request import urlretrieve
import pandas as pd

data = Path(__file__).resolve().parents[1] / "data"
raw = data / "raw"
raw.mkdir(exist_ok=True)
files = []
for url in (data / "sources.txt").read_text().splitlines():
    path = raw / url.split("/")[-1]
    if not path.exists():
        print("Downloading", path.name)
        urlretrieve(url, path)
    files.append(path)

# Indego identifies station 3000 as a virtual checkout location.
stations = pd.read_csv(next(p for p in files if p.suffix == ".csv"))
names = stations.dropna(subset=["Station_ID"]).set_index("Station_ID").Station_Name
assert names[3000] == "Virtual Station"

quarters = []
columns = ["trip_id", "duration", "start_time", "start_station", "bike_type"]
for path in sorted(files, key=lambda p: p.name.lower()):
    if path.suffix != ".zip":
        continue
    year, quarter = path.stem.lower().split("-")[-2:]
    period = pd.Period(year + quarter, freq="Q")
    rides = pd.read_csv(path, usecols=columns)
    # The timestamp format changed in Q3 2026. Only the local date is needed.
    dates = pd.to_datetime(rides.start_time.str.split(" ", n=1).str[0])
    expected = pd.date_range(period.start_time, period.end_time, freq="D")
    assert set(dates.unique()) == set(expected), path.name
    assert rides.trip_id.is_unique and not rides.isna().any().any(), path.name
    assert rides.duration.between(1, 1440).all(), path.name
    assert set(rides.bike_type) == {"standard", "electric"}, path.name

    # Keep published minutes for the main analysis. Test long rides separately.
    rides["capped"] = rides.duration.clip(upper=60)
    summary = rides.groupby(["start_station", "bike_type"], as_index=False).agg(
        trips=("trip_id", "size"), minutes=("duration", "sum"),
        capped_minutes=("capped", "sum")
    )
    summary.insert(0, "period", str(period))
    summary["station_name"] = summary.start_station.map(names)
    assert summary.station_name.notna().all(), path.name
    print(period, len(rides), "trips")
    quarters.append(summary)

table = pd.concat(quarters, ignore_index=True)
table.to_csv(data / "rides.csv", index=False)
