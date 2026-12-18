# ============================================================
# POLAR NIGHT AND MIDNIGHT SUN PERIODS BY LATITUDE
# ============================================================
#
# The sun never rises if its altitude at solar noon stays
# below h0:        90 - lat + dec < h0  =>  dec < lat - 90 + h0
#
# The sun never sets if its altitude at solar midnight stays
# above h0:        lat - 90 + dec > h0  =>  dec > 90 - lat + h0
#
# h0 = -0.833 deg is the standard sunrise/sunset altitude
# (sun's upper edge, standard refraction), as used by suncalc.
# A negative h0 SHORTENS polar night and LENGTHENS the
# midnight sun. A raised local horizon (h0 > 0) does the
# opposite.
#
# Solar declination: low-precision formula (Astronomical
# Almanac), good to about 0.01 deg, i.e. dates to about a day.
# ============================================================

year <- 2026

places <- data.frame(
  name = c("Kilpisjärvi", "Utsjoki", "Nuorgam"),
  lat  = c(69.06, 69.91, 70.08)
)

solar_declination <- function(date) {
  # Days since J2000.0 (2000-01-01 12:00 UTC), evaluated at 12:00 UTC of `date`
  n <- as.numeric(date - as.Date("2000-01-01"))
  g <- (357.529 + 0.98560028 * n) * pi / 180
  q <- 280.459 + 0.98564736 * n
  L <- (q + 1.915 * sin(g) + 0.020 * sin(2 * g)) * pi / 180
  e <- (23.439 - 3.6e-7 * n) * pi / 180
  asin(sin(e) * sin(L)) * 180 / pi
}

# Wide range so a polar night spanning New Year is complete
dates <- seq(
  as.Date(sprintf("%d-11-01", year - 1)),
  as.Date(sprintf("%d-02-28", year + 1)),
  by = "day"
)
dec <- solar_declination(dates)

# Continuous runs where `mask` is TRUE that touch `year`
runs_in_year <- function(mask, type) {
  r <- rle(mask)
  end <- cumsum(r$lengths)
  start <- end - r$lengths + 1
  keep <- r$values
  out <- data.frame(
    type  = type,
    start = dates[start[keep]],
    end   = dates[end[keep]]
  )
  out <- out[
    out$end >= as.Date(sprintf("%d-01-01", year)) &
      out$start <= as.Date(sprintf("%d-12-31", year)), ,
    drop = FALSE
  ]
  out$days <- as.numeric(out$end - out$start) + 1
  out
}

polar_periods <- function(lat, h0 = -0.833) {
  rbind(
    runs_in_year(dec < lat - 90 + h0, "Polar night"),
    runs_in_year(dec > 90 - lat + h0, "Midnight sun")
  )
}

show <- function(label, res) {
  cat("\n", label, "\n", sep = "")
  res$start <- format(res$start, "%d %b %Y")
  res$end   <- format(res$end,   "%d %b %Y")
  print(res, row.names = FALSE)
}

# Standard definition at each place
for (i in seq_len(nrow(places))) {
  show(
    sprintf("%s (%.2f N), h0 = -0.833", places$name[i], places$lat[i]),
    polar_periods(places$lat[i])
  )
}

# Kilpisjärvi under other assumptions
show(
  "Kilpisjärvi, sun's centre, no refraction (h0 = 0)",
  polar_periods(69.06, h0 = 0)
)
show(
  "Kilpisjärvi, local horizon raised 1.5 deg by fells (h0 = +0.667)",
  polar_periods(69.06, h0 = -0.833 + 1.5)
)
