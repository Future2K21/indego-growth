# Analyst notes

## Talking points

**Growth.** The average ride shortened by about 19 seconds. An additional 76,058 trips more than offset that decline. Electric bike minutes rose 30.0% while standard bike minutes fell 12.1%. Changes in fleet availability could affect that mix.

**Expansion.** Of the 275 shared station IDs, 166 gained minutes. Look for repeated shortages at the two stations with the largest absolute increases. Completed trips alone cannot tell us how often someone walked away because no bike was available.

## Reading the outputs

| File | What each row represents |
|---|---|
| quarterly.csv | One quarter. Growth compares each measure with the same quarter one year earlier. |
| jan_sep.csv | One year through September. Growth uses nine-month totals. |
| stations.csv | One station ID with Q3 starts in at least one comparison year, ranked by change in minutes. |
| cohorts.csv | One group of station IDs, classified by which quarters had departures. |

Year-over-year growth equals 100 × (current / previous − 1). Blank values mean the comparison period is unavailable. A value of 14.24 means 14.24%. The scripts round after calculating changes.

## Input and edits

- Each input row combines a quarter, starting station and bike type. Trips count checkouts. Minutes sum the published durations. Capped minutes sum the smaller of each ride’s duration and 60 minutes.
- Run `python src/prepare.py` from the project root to rebuild the input from the public archives. It downloads missing files to `data/raw`, checks unique trip IDs within each file, verifies date coverage and checks duration bounds. The packaged input works offline.
- To test a different cap, edit `clip(upper=60)` in the preparation script and rebuild. For a different station comparison, update the two quarter labels in the chosen analysis script and the corresponding checks. Keep reporting periods aligned across languages.
- An active station has at least one recorded departure. All years use the same station name lookup. Station 3000 represents virtual checkouts. The analysis excludes those starts and retains trips ending there.
- Indego caps published rides at 24 hours. The 60-minute test limits the influence of very long trips. No fare or expense assumptions enter the calculations.
