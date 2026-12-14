# Run from the project folder with Rscript src/analysis.R. Base R only.
out <- "results/r"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
data <- read.csv("data/rides.csv", stringsAsFactors = FALSE)
rides <- subset(data, start_station != 3000)  # Exclude the virtual station.
rides$electric_minutes <- ifelse(rides$bike_type == "electric", rides$minutes, 0)

# 1. Compare each quarter with the same quarter a year earlier.
q <- aggregate(cbind(trips, minutes, capped_minutes, electric_minutes) ~ period, rides, sum)
counts <- aggregate(start_station ~ period, rides, function(x) length(unique(x)))
q$stations <- counts$start_station[match(q$period, counts$period)]
q$standard_minutes <- q$minutes - q$electric_minutes
q$avg_minutes <- q$minutes / q$trips
q$minutes_per_station <- q$minutes / q$stations
previous_period <- paste0(as.integer(substr(q$period, 1, 4)) - 1, substr(q$period, 5, 6))
prior <- match(previous_period, q$period)
metrics <- c("minutes", "trips", "avg_minutes", "stations", "minutes_per_station", "capped_minutes")
for (metric in metrics) {
  q[[paste0(metric, "_yoy_pct")]] <- round(100 * (q[[metric]] / q[[metric]][prior] - 1), 2)
}
q$avg_minutes <- round(q$avg_minutes, 2)
q$minutes_per_station <- round(q$minutes_per_station, 1)
q <- q[c("period", "trips", "minutes", "stations", "capped_minutes", "electric_minutes",
         "standard_minutes", "avg_minutes", "minutes_per_station", paste0(metrics, "_yoy_pct"))]
write.csv(q, file.path(out, "quarterly.csv"), row.names = FALSE, na = "")

# 2. Use the same nine months for every year.
nine_months <- subset(q, !endsWith(period, "Q4"))
nine_months$year <- as.integer(substr(nine_months$period, 1, 4))
ytd <- aggregate(cbind(trips, minutes) ~ year, nine_months, sum)
prior <- match(ytd$year - 1, ytd$year)
ytd$minutes_yoy_pct <- round(100 * (ytd$minutes / ytd$minutes[prior] - 1), 2)
write.csv(ytd, file.path(out, "jan_sep.csv"), row.names = FALSE, na = "")

# 3. Separate stations with starts in both periods from those in just one.
sample <- subset(rides, period %in% c("2025Q3", "2026Q3"))
sample$prior_minutes <- ifelse(sample$period == "2025Q3", sample$minutes, 0)
sample$current_minutes <- ifelse(sample$period == "2026Q3", sample$minutes, 0)
sites <- aggregate(cbind(prior_minutes, current_minutes) ~ start_station + station_name, sample, sum)
sites$change <- sites$current_minutes - sites$prior_minutes
sites$cohort <- "Both"
sites$cohort[sites$prior_minutes == 0] <- "Current only"
sites$cohort[sites$current_minutes == 0] <- "Prior only"
sites <- sites[order(-sites$change, sites$start_station), ]
write.csv(sites, file.path(out, "stations.csv"), row.names = FALSE)
sites$stations <- 1
cohorts <- aggregate(cbind(stations, prior_minutes, current_minutes, change) ~ cohort, sites, sum)
write.csv(cohorts, file.path(out, "cohorts.csv"), row.names = FALSE)
print(ytd)
print(cohorts)
