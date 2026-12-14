-- Run with the SQLite command-line shell from the project root.
-- Create results/sql first. All database objects are temporary.
.bail on
.headers on
.mode csv
CREATE TEMP TABLE rides (
    period TEXT, start_station INTEGER, bike_type TEXT, trips INTEGER,
    minutes INTEGER, capped_minutes INTEGER, station_name TEXT
);
.import --csv --skip 1 data/rides.csv rides
DELETE FROM rides WHERE start_station = 3000;  -- Virtual station

-- 1. Keep unrounded averages for growth rates. Match the same quarter last year.
CREATE TEMP VIEW quarters AS
SELECT period, SUM(trips) AS trips, SUM(minutes) AS minutes,
       COUNT(DISTINCT start_station) AS stations, SUM(capped_minutes) AS capped_minutes,
       SUM(CASE WHEN bike_type = 'electric' THEN minutes ELSE 0 END) AS electric_minutes,
       SUM(CASE WHEN bike_type = 'standard' THEN minutes ELSE 0 END) AS standard_minutes,
       1.0 * SUM(minutes) / SUM(trips) AS avg_minutes,
       1.0 * SUM(minutes) / COUNT(DISTINCT start_station) AS minutes_per_station
FROM rides
GROUP BY period;

.once results/sql/quarterly.csv
SELECT a.period, a.trips, a.minutes, a.stations, a.capped_minutes,
       a.electric_minutes, a.standard_minutes,
       ROUND(a.avg_minutes, 2) AS avg_minutes,
       ROUND(a.minutes_per_station, 1) AS minutes_per_station,
       ROUND(100.0 * a.minutes / b.minutes - 100, 2) AS minutes_yoy_pct,
       ROUND(100.0 * a.trips / b.trips - 100, 2) AS trips_yoy_pct,
       ROUND(100.0 * a.avg_minutes / b.avg_minutes - 100, 2) AS avg_minutes_yoy_pct,
       ROUND(100.0 * a.stations / b.stations - 100, 2) AS stations_yoy_pct,
       ROUND(100.0 * a.minutes_per_station / b.minutes_per_station - 100, 2) AS minutes_per_station_yoy_pct,
       ROUND(100.0 * a.capped_minutes / b.capped_minutes - 100, 2) AS capped_minutes_yoy_pct
FROM quarters a LEFT JOIN quarters b
  ON b.period = (SUBSTR(a.period, 1, 4) - 1) || SUBSTR(a.period, 5)
ORDER BY a.period;

-- 2. Compare January through September across all years.
.once results/sql/jan_sep.csv
WITH ytd AS (
    SELECT CAST(SUBSTR(period, 1, 4) AS INT) AS year, SUM(trips) AS trips, SUM(minutes) AS minutes
    FROM quarters WHERE SUBSTR(period, 5) <> 'Q4'
    GROUP BY year
)
SELECT a.*, ROUND(100.0 * a.minutes / b.minutes - 100, 2) AS minutes_yoy_pct
FROM ytd a LEFT JOIN ytd b ON b.year = a.year - 1
ORDER BY a.year;

-- 3. Count each station once, including IDs with starts in just one quarter.
CREATE TEMP VIEW sites AS
WITH totals AS (
    SELECT start_station, station_name,
           SUM(CASE WHEN period = '2025Q3' THEN minutes ELSE 0 END) AS prior_minutes,
           SUM(CASE WHEN period = '2026Q3' THEN minutes ELSE 0 END) AS current_minutes
    FROM rides WHERE period IN ('2025Q3','2026Q3')
    GROUP BY start_station, station_name
)
SELECT *, current_minutes - prior_minutes AS change,
       CASE WHEN prior_minutes = 0 THEN 'Current only'
            WHEN current_minutes = 0 THEN 'Prior only'
            ELSE 'Both' END AS cohort
FROM totals;

.once results/sql/stations.csv
SELECT * FROM sites ORDER BY change DESC, start_station;

.once results/sql/cohorts.csv
SELECT cohort, COUNT(*) AS stations, SUM(prior_minutes) AS prior_minutes,
       SUM(current_minutes) AS current_minutes, SUM(change) AS change
FROM sites GROUP BY cohort ORDER BY cohort;
