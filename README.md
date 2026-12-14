# Philadelphia bike share growth

**Should Indego add more stations?** Ride minutes grew 14.2% in Q3 2026, just behind the 15.2% increase in active stations. Before committing to more locations, I would test whether keeping bikes available at busy stations generates enough additional rides to cover the cost.

[Two-slide executive brief](report/Indego_Growth.pdf) · [Python](src/analysis.py) · [SQL](src/analysis.sql) · [R](src/analysis.R) · [Quarterly results](results/python/quarterly.csv)

![Quarterly ride minutes in 2025 and 2026, with the largest year-over-year increase in Q2](report/growth.png)

## How fast is the program growing?

For this case study, I assume revenue rises with time spent riding. Total ride minutes equal trips multiplied by average trip duration. Comparing the same months year over year helps account for seasonal demand.

| Measure | Q3 2025 | Q3 2026 | Change |
|---|---:|---:|---:|
| Trips | 465,452 | 541,510 | +16.3% |
| Minutes per trip | 17.30 | 16.99 | −1.8% |
| Total minutes | 8,051,562 | 9,197,817 | +14.2% |
| Active starting stations | 283 | 326 | +15.2% |
| Minutes per station | 28,451 | 28,214 | −0.8% |

Q3 growth slowed from 21.2% a year earlier. The [January–September comparison](results/python/jan_sep.csv) tells a different story. Growth accelerated from 13.1% to 18.9%, with Q2 accounting for 2.07 million of the 3.35 million additional minutes. Capping each ride at 60 minutes as a sensitivity check leaves Q3 growth at 14.2% after rounding.

## Is expansion outpacing demand?

The slight decline in minutes per station is worth monitoring. A station that opened in September counts as much as one open all quarter. To check whether demand weakened at existing locations, I matched station IDs across both quarters.

| [Station group](results/python/cohorts.csv) | IDs | Change in ride minutes |
|---|---:|---:|
| Starts in both quarters | 275 | +462,675 |
| Starts only in Q3 2026 | 51 | +1,001,554 |
| Starts only in Q3 2025 | 8 | −317,974 |
| **Net change** | | **+1,146,255** |

Minutes rose 6.0% across shared IDs. That weakens the case for a systemwide pause. A missing ID can reflect a move or temporary closure. Trip records alone cannot establish unmet demand or profitability.

## What would I test?

[Girard Station (MFL) and 23rd & Fairmount](results/python/stations.csv) led shared stations with gains of 31,390 and 26,351 minutes. First use Indego’s live station feed to check for repeated periods with no bikes. If shortages recur, schedule extra bike deliveries for eight weeks.

Compare the change in weekly ride minutes from the preceding eight weeks against similar areas with unchanged service. Count nearby stations to catch riders switching locations. Expand the pilot only if bike availability improves and the value of added minutes exceeds delivery costs. Pricing and cost data would be needed for that decision.

## Run the analysis

Extract the project and open a terminal in its root folder. Choose any one implementation. Each reads [the same input](data/rides.csv) and writes four CSVs to its own folder under `results`. The SQL folder is already included.

| Language | Command | Tested with |
|---|---|---|
| Python | `python src/analysis.py` | Python 3.12 and pandas 2.2.3 |
| SQL | `sqlite3 :memory: ".read src/analysis.sql"` | SQLite command-line shell 3.46.1 |
| R | `Rscript src/analysis.R` | Base R 4.5.0 |

For Python, install pandas with `python -m pip install -r requirements.txt`. The SQL file uses SQLite shell commands for CSV import and export. R and SQLite can both run without Python.

After running all three, use `python src/check.py` to compare every output cell and reconcile station and bike totals. [Analyst notes](report/notes.md) explain the calculations and what to edit.

## Data

The only source is [Indego’s public data page](https://www.rideindego.com/about/data/). The [source list](data/sources.txt) includes 11 quarterly archives from January 2024 through September 2026 and the October 15, 2026 station table. The analysis covers 3,858,175 trips after excluding 134 virtual starts. This independent case study uses ride time as a revenue proxy. Indego’s actual financial results are outside its scope.
