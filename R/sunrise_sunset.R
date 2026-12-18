# ============================================================
# SUNRISE AND SUNSET: ANNUAL CURVES AND ASTRONOMICAL EVENTS
# ============================================================

# Install once if necessary:
# install.packages(c(
#   "suncalc", "lubridate", "dplyr", "ggplot2",
#   "ggrepel", "zoo", "astronomyengine"
# ))

library(suncalc)
library(lubridate)
library(dplyr)
library(ggplot2)
library(ggrepel)
library(zoo)
library(astronomyengine)
library(grid)

# ============================================================
# 1. SETTINGS
# ============================================================

year <- 2026

# Select location:
location <- "Helsinki"
# location <- "Lucky Lake"
# location <- "Kilpisjärvi"

locations <- list(
  
  "Helsinki" = list(
    lat = 60.1699,
    lon = 24.9384,
    tz = "Europe/Helsinki",
    standard_offset = 2
  ),
  
  "Lucky Lake" = list(
    lat = 50.998,
    lon = -107.150,
    tz = "America/Regina",
    standard_offset = -6
  ),
  
  "Kilpisjärvi" = list(
    lat = 69.06000,
    lon = 20.54889,
    tz = "Europe/Helsinki",
    standard_offset = 2
  )
)

loc <- locations[[location]]
if (is.null(loc)) stop("Unknown location")

# Colors
col_sunrise <- "#B85C00"
col_sunset  <- "#2166AC"
col_noon    <- "#666666"
col_dst     <- "#B22222"
col_season  <- "#26834A"

col_polar_night <- "#3B4A6B"
col_polar_day   <- "#E8A317"

smooth_days <- 7

# Text/line scale for the saved PNG and PDF (16 x 11 in).
# 1 = same as on screen; increase for larger text in files.
export_scale <- 1.7

# ============================================================
# 2. HELPER FUNCTIONS
# ============================================================

clock_hours <- function(x, tz) {
  
  lt <- as.POSIXlt(x, tz = tz)
  
  lt$hour + lt$min / 60 + lt$sec / 3600
}

# Clock hours with a fixed UTC offset.
# Used for calculating astronomical daily changes.
fixed_hours <- function(x, offset) {
  
  lt <- as.POSIXlt(
    x + offset * 3600,
    tz = "UTC"
  )
  
  lt$hour + lt$min / 60 + lt$sec / 3600
}

# Near the midnight sun, sunset can fall after midnight
# (e.g. 00:40) and sunrise before it (e.g. 23:50 the day
# before). Express those as 24.67 h and -0.17 h so the
# curves stay continuous instead of jumping across the plot.
unwrap_sunrise <- function(h, noon) {
  ifelse(!is.na(h) & h > noon, h - 24, h)
}

unwrap_sunset <- function(h, noon) {
  ifelse(!is.na(h) & h < noon, h + 24, h)
}

# Select a unique extremum.
# If there are ties, choose the middle date.
single_extremum <- function(data, variable,
                            direction = "max") {
  
  x <- data[[variable]]
  
  target <- if (direction == "max") {
    max(x, na.rm = TRUE)
  } else {
    min(x, na.rm = TRUE)
  }
  
  idx <- which(
    is.finite(x) &
      abs(x - target) < 1e-10
  )
  
  data[idx[ceiling(length(idx) / 2)], , drop = FALSE]
}

# ============================================================
# 3. CALCULATE SUNRISE AND SUNSET
# ============================================================

# Include surrounding dates to avoid edge effects
# when calculating moving averages, and so that a polar
# night spanning New Year gets its true start and end.

all_dates <- seq(
  as.Date(sprintf("%d-11-01", year - 1)),
  as.Date(sprintf("%d-02-28", year + 1)),
  by = "day"
)

sun_all <- getSunlightTimes(
  date = all_dates,
  lat = loc$lat,
  lon = loc$lon,
  keep = c("sunrise", "sunset", "solarNoon"),
  tz = loc$tz
) %>%
  arrange(date) %>%
  mutate(
    
    sunrise_hour = clock_hours(sunrise, loc$tz),
    sunset_hour  = clock_hours(sunset, loc$tz),
    noon_hour    = clock_hours(solarNoon, loc$tz),
    
    sunrise_std = fixed_hours(
      sunrise, loc$standard_offset
    ),
    
    sunset_std = fixed_hours(
      sunset, loc$standard_offset
    ),
    
    noon_std = fixed_hours(
      solarNoon, loc$standard_offset
    ),
    
    sunrise_hour = unwrap_sunrise(sunrise_hour, noon_hour),
    sunset_hour  = unwrap_sunset(sunset_hour, noon_hour),
    sunrise_std  = unwrap_sunrise(sunrise_std, noon_std),
    sunset_std   = unwrap_sunset(sunset_std, noon_std)
  )

# ------------------------------------------------------------
# Polar night / midnight sun
# ------------------------------------------------------------

# suncalc returns NA when the sun does not rise or set.
# The sun's altitude at solar noon tells which case it is.

noon_alt <- getSunlightPosition(
  data = data.frame(
    date = sun_all$solarNoon,
    lat = loc$lat,
    lon = loc$lon
  ),
  keep = "altitude"
)$altitude

sun_all <- sun_all %>%
  mutate(
    polar = case_when(
      is.na(sunrise) & is.na(sunset) & noon_alt > 0 ~
        "Midnight sun",
      is.na(sunrise) & is.na(sunset) ~
        "Polar night (kaamos)",
      TRUE ~ NA_character_
    ),
    # A lone sunrise or sunset on a transition day would be
    # a stray point; drop it.
    sunrise_hour = ifelse(is.na(sunset), NA, sunrise_hour),
    sunset_hour  = ifelse(is.na(sunrise), NA, sunset_hour),
    sunrise_std  = ifelse(is.na(sunset), NA, sunrise_std),
    sunset_std   = ifelse(is.na(sunrise), NA, sunset_std)
  )

# ============================================================
# 4. DAILY CHANGES
# ============================================================

sun_all <- sun_all %>%
  mutate(
    
    delta_sunrise =
      60 * (sunrise_std - lag(sunrise_std)),
    
    delta_sunset =
      60 * (sunset_std - lag(sunset_std)),
    
    change_sunrise = zoo::rollapply(
      delta_sunrise,
      width = smooth_days,
      FUN = mean,
      fill = NA,
      align = "center"
    ),
    
    change_sunset = zoo::rollapply(
      delta_sunset,
      width = smooth_days,
      FUN = mean,
      fill = NA,
      align = "center"
    )
  )

sun <- sun_all %>%
  filter(lubridate::year(date) == !!year)

# Continuous polar periods (true start/end, possibly in the
# neighbouring year), clipped to the plotted year for shading.

year_start <- as.Date(sprintf("%d-01-01", year))
year_end   <- as.Date(sprintf("%d-12-31", year))

polar_runs <- rle(ifelse(is.na(sun_all$polar), "", sun_all$polar))
run_end    <- cumsum(polar_runs$lengths)
run_start  <- run_end - polar_runs$lengths + 1

polar <- data.frame(
  type  = polar_runs$values,
  start = sun_all$date[run_start],
  end   = sun_all$date[run_end]
) %>%
  filter(
    type != "",
    end >= year_start,
    start <= year_end
  ) %>%
  mutate(
    days = as.numeric(end - start) + 1,
    xmin = pmax(start - 0.5, year_start),
    xmax = pmin(end + 0.5, year_end),
    label = paste0(
      type, "\n",
      format(start, "%d %b"), " \u2013 ",
      format(end, "%d %b"),
      "\n(", days, " days)"
    )
  )

# ============================================================
# 5. FOUR FASTEST DAILY CHANGES
# ============================================================

changes <- bind_rows(
  
  single_extremum(
    sun, "change_sunrise", "min"
  ) %>%
    mutate(
      event = "Sunrise earlier",
      rate = change_sunrise,
      y = sunrise_hour,
      series = "Sunrise"
    ),
  
  single_extremum(
    sun, "change_sunrise", "max"
  ) %>%
    mutate(
      event = "Sunrise later",
      rate = change_sunrise,
      y = sunrise_hour,
      series = "Sunrise"
    ),
  
  single_extremum(
    sun, "change_sunset", "min"
  ) %>%
    mutate(
      event = "Sunset earlier",
      rate = change_sunset,
      y = sunset_hour,
      series = "Sunset"
    ),
  
  single_extremum(
    sun, "change_sunset", "max"
  ) %>%
    mutate(
      event = "Sunset later",
      rate = change_sunset,
      y = sunset_hour,
      series = "Sunset"
    )
  
) %>%
  mutate(
    label = paste0(
      event, "\n",
      format(date, "%d %b"),
      "\n",
      sprintf("%+.2f min/day", rate)
    )
  )

# ============================================================
# 6. EARLIEST AND LATEST SUNRISE AND SUNSET
# ============================================================

extrema <- bind_rows(
  
  single_extremum(
    sun, "sunrise_hour", "min"
  ) %>%
    mutate(
      event = "Earliest sunrise",
      y = sunrise_hour,
      series = "Sunrise"
    ),
  
  single_extremum(
    sun, "sunrise_hour", "max"
  ) %>%
    mutate(
      event = "Latest sunrise",
      y = sunrise_hour,
      series = "Sunrise"
    ),
  
  single_extremum(
    sun, "sunset_hour", "min"
  ) %>%
    mutate(
      event = "Earliest sunset",
      y = sunset_hour,
      series = "Sunset"
    ),
  
  single_extremum(
    sun, "sunset_hour", "max"
  ) %>%
    mutate(
      event = "Latest sunset",
      y = sunset_hour,
      series = "Sunset"
    )
  
) %>%
  mutate(
    label = paste0(
      event, "\n",
      format(date, "%d %b")
    )
  )

# ============================================================
# 7. SOLSTICES AND EQUINOXES
# ============================================================

# Exact astronomical events in UTC
seasons_utc <- astronomyengine::astro_seasons(year)

season_names <- c(
  "March equinox",
  "June solstice",
  "September equinox",
  "December solstice"
)

season_times <- as.POSIXct(
  unlist(seasons_utc),
  origin = "1970-01-01",
  tz = "UTC"
)

seasons <- data.frame(
  event = season_names,
  datetime = season_times
) %>%
  mutate(
    date = as.Date(datetime, tz = loc$tz),
    label = paste0(
      event, "\n",
      format(date, "%d %b")
    )
  )

# ============================================================
# 8. DAYLIGHT SAVING TRANSITIONS
# ============================================================

# Detect actual UTC-offset changes in the selected
# location's time zone, rather than assuming EU rules.

offset_seconds <- function(x, tz) {
  as.numeric(
    as.POSIXct(
      format(x, tz = tz, usetz = FALSE),
      tz = "UTC"
    ) - x,
    units = "secs"
  )
}

# Sample at LOCAL noon each day. Clock changes happen at
# night, so local noon on the changeover day already has
# the new offset. (Sampling at 00:00 UTC flagged the day
# AFTER the change.)
local_noons <- as.POSIXct(
  paste(
    seq(
      as.Date(sprintf("%d-01-01", year)),
      as.Date(sprintf("%d-12-31", year)),
      by = "day"
    ),
    "12:00:00"
  ),
  tz = loc$tz
)

offsets <- offset_seconds(local_noons, loc$tz)

transition_idx <- which(diff(offsets) != 0) + 1

dst <- data.frame(
  date = as.Date(character()),
  label = character()
)

if (length(transition_idx) > 0) {

  dst <- data.frame(
    date = as.Date(
      format(local_noons[transition_idx], tz = loc$tz)
    ),
    direction = sign(
      offsets[transition_idx] -
        offsets[transition_idx - 1]
    )
  ) %>%
    mutate(
      label = paste0(
        ifelse(
          direction > 0,
          "DST begins",
          "DST ends"
        ),
        "\n",
        format(date, "%d %b")
      )
    )
}

# ============================================================
# 9. MONTH BOUNDARIES
# ============================================================

month_starts <- seq(
  as.Date(sprintf("%d-01-01", year)),
  as.Date(sprintf("%d-12-01", year)),
  by = "month"
)

month_ends <- c(
  month_starts[-1] - 1,
  as.Date(sprintf("%d-12-31", year))
)

month_midpoints <- month_starts +
  as.numeric(month_ends - month_starts) / 2

# ============================================================
# 10. COMPACT ANNOTATION POSITIONS
# ============================================================

# Combine sunrise/sunset extrema and fastest changes
events <- bind_rows(
  
  extrema %>%
    mutate(
      category = "Extremum"
    ) %>%
    select(
      date, y, label, series, category
    ),
  
  changes %>%
    mutate(
      category = "Fastest change"
    ) %>%
    select(
      date, y, label, series, category
    )
  
)

# Join sunrise and sunset times at each event date.
# This allows label placement relative to the curves.

events <- events %>%
  left_join(
    sun %>%
      select(
        date,
        sunrise_hour,
        sunset_hour
      ),
    by = "date"
  )

# ------------------------------------------------------------
# Vertical range
# ------------------------------------------------------------

# At high latitudes sunrise can be just before midnight
# (< 0 h) and sunset just after it (> 24 h); widen the axis
# for those, and leave a strip at the top for the polar
# period labels when there are any.

y_lo <- min(
  1.5,
  floor(min(sun$sunrise_hour, na.rm = TRUE)) - 0.5
)

y_hi <- max(
  23.5,
  ceiling(max(sun$sunset_hour, na.rm = TRUE)) + 0.5
)

if (nrow(polar) > 0) y_hi <- y_hi + 1.5

polar_label_y <- y_hi - 0.9

# Place annotations near their curves.
#
# Sunrise:
#   extrema slightly below the curve
#   fastest changes slightly above the curve
#
# Sunset:
#   extrema slightly above the curve
#   fastest changes slightly below the curve
#
# Thus, some labels occupy the space between
# the sunrise and sunset curves.

events <- events %>%
  mutate(
    
    label_y = case_when(
      
      series == "Sunrise" &
        category == "Extremum" ~
        sunrise_hour - 1.25,
      
      series == "Sunrise" &
        category == "Fastest change" ~
        sunrise_hour + 1.45,
      
      series == "Sunset" &
        category == "Extremum" ~
        sunset_hour + 1.25,
      
      series == "Sunset" &
        category == "Fastest change" ~
        sunset_hour - 1.45
      
    ),
    
    # Keep labels within the plot
    label_y = pmax(
      y_lo + 0.5,
      pmin(y_hi - 0.5, label_y)
    )
  )

# ------------------------------------------------------------
# Solstice/equinox and DST labels
# ------------------------------------------------------------

# Anchor these on their vertical lines at solar-noon height;
# seasons go just above the noon line, DST just below it.

seasons <- seasons %>%
  left_join(
    sun %>%
      select(date, noon_hour),
    by = "date"
  ) %>%
  mutate(
    y = noon_hour,
    label_y = noon_hour + 1.6,
    key = "Season"
  )

if (nrow(dst) > 0) {
  
  dst <- dst %>%
    left_join(
      sun %>%
        select(date, noon_hour),
      by = "date"
    ) %>%
    mutate(
      y = noon_hour,
      label_y = noon_hour - 1.6,
      key = "DST"
    )
}

# ------------------------------------------------------------
# ALL labels in ONE data frame
# ------------------------------------------------------------

# ggrepel only keeps labels apart within a single layer.
# With three geom_label_repel() layers, labels from
# different layers overlapped freely. Putting everything
# in one layer lets them repel each other.
#
# Each label is anchored at the TRUE point (y) and pushed
# to its preferred position with nudge_y. Previously the
# label's own position (label_y) was used as the anchor,
# so the connector pointed at empty space, not the curve.

label_cols <- c("date", "y", "label_y", "label", "key")

labels_df <- bind_rows(
  
  events %>%
    mutate(key = series) %>%
    select(all_of(label_cols)),
  
  seasons %>%
    select(all_of(label_cols)),
  
  if (nrow(dst) > 0) {
    dst %>% select(all_of(label_cols))
  }
  
) %>%
  mutate(
    nudge = label_y - y
  )

# Invisible obstacles along the three curves: empty labels
# that ggrepel avoids but does not draw. This keeps boxes
# from sitting on top of the lines.

obstacle_step <- 3

obstacles <- sun %>%
  filter(row_number() %% obstacle_step == 1) %>%
  {
    bind_rows(
      transmute(., date, y = sunrise_hour, key = "Sunrise"),
      transmute(., date, y = sunset_hour,  key = "Sunset"),
      transmute(., date, y = noon_hour,    key = "Solar noon")
    )
  } %>%
  filter(!is.na(y)) %>%
  mutate(
    label_y = y,
    label = "",
    nudge = 0
  )

# Keep other labels away from the polar period labels too.
if (nrow(polar) > 0) {
  
  polar_obstacles <- bind_rows(lapply(seq_len(nrow(polar)), function(i) {
    data.frame(
      date = seq(polar$xmin[i] + 0.5, polar$xmax[i] - 0.5, by = 2),
      y = polar_label_y,
      key = "Season"
    )
  })) %>%
    mutate(label_y = y, label = "", nudge = 0)
  
  obstacles <- bind_rows(obstacles, polar_obstacles)
}

repel_df <- bind_rows(labels_df, obstacles)

# Polar period labels sit at the top of their shaded band.
# A band touching the start/end of the year is labelled
# from that edge so the text stays inside the plot.

if (nrow(polar) > 0) {
  
  polar <- polar %>%
    mutate(
      label_x = case_when(
        xmin <= year_start ~ xmin + 1,
        xmax >= year_end   ~ xmax - 1,
        TRUE ~ xmin + (xmax - xmin) / 2
      ),
      hjust = case_when(
        xmin <= year_start ~ 0,
        xmax >= year_end   ~ 1,
        TRUE ~ 0.5
      )
    )
}

y_breaks <- seq(
  2 * floor(y_lo / 2),
  2 * ceiling(y_hi / 2),
  by = 2
)

# ============================================================
# 11. COMPACT MAIN PLOT
# ============================================================

# fs scales text, points and lines together: 1 for the
# screen, export_scale for the saved files. The label
# layout is recomputed for each size, so labels still
# avoid each other at the larger text size.

make_plot <- function(fs = 1) {
  
  lw <- fs^0.6
  
  g <- ggplot(sun, aes(x = date))
  
  # ------------------------------------------------------
  # Polar night / midnight sun shading
  # ------------------------------------------------------
  
  if (nrow(polar) > 0) {
    g <- g +
      geom_rect(
        data = polar,
        aes(
          xmin = xmin, xmax = xmax,
          ymin = -Inf, ymax = Inf,
          fill = type
        ),
        inherit.aes = FALSE,
        alpha = 0.13,
        show.legend = FALSE
      ) +
      scale_fill_manual(
        values = c(
          "Polar night (kaamos)" = col_polar_night,
          "Midnight sun" = col_polar_day
        )
      )
  }
  
  g <- g +
    
    # Month boundaries
    geom_vline(
      xintercept = month_starts,
      color = "grey85",
      linetype = "dashed",
      linewidth = 0.4 * lw
    ) +
    
    # Solstices and equinoxes
    geom_vline(
      data = seasons,
      aes(xintercept = date),
      color = col_season,
      linetype = "dotdash",
      linewidth = 0.65 * lw
    ) +
    
    # DST transitions
    geom_vline(
      data = dst,
      aes(xintercept = date),
      color = col_dst,
      linetype = "dotted",
      linewidth = 0.8 * lw
    ) +
    
    # Sunrise, sunset and solar noon (gaps = polar periods)
    geom_line(
      aes(y = sunrise_hour, color = "Sunrise"),
      linewidth = 1.05 * lw,
      na.rm = TRUE
    ) +
    
    geom_line(
      aes(y = sunset_hour, color = "Sunset"),
      linewidth = 1.05 * lw,
      na.rm = TRUE
    ) +
    
    geom_line(
      aes(y = noon_hour, color = "Solar noon"),
      linewidth = 0.65 * lw,
      linetype = "dashed",
      na.rm = TRUE
    ) +
    
    # Sunrise/sunset event points
    geom_point(
      data = events,
      aes(x = date, y = y, color = series),
      size = 2.6 * fs^0.8,
      inherit.aes = FALSE
    )
  
  # Polar period labels
  if (nrow(polar) > 0) {
    g <- g +
      geom_label(
        data = polar,
        aes(
          x = label_x,
          y = polar_label_y,
          label = label,
          hjust = hjust
        ),
        inherit.aes = FALSE,
        color = col_polar_night,
        fill = "white",
        size = 2.8 * fs,
        lineheight = 0.9,
        label.size = 0.2 * sqrt(fs),
        label.padding = unit(0.15, "lines")
      )
  }
  
  g +
    
    # All other annotations: one repel layer
    geom_label_repel(
      data = repel_df,
      aes(
        x = date,
        y = y,
        label = label,
        color = key
      ),
      inherit.aes = FALSE,
      show.legend = FALSE,
      
      # Start each label at its preferred offset
      nudge_y = repel_df$nudge,
      direction = "both",
      
      # Compact boxes
      size = 2.7 * fs,
      lineheight = 0.90,
      fill = "white",
      label.size = 0.2 * sqrt(fs),
      label.padding = unit(0.15, "lines"),
      
      box.padding = 0.3,
      point.padding = 0.2,
      
      force = 2,
      force_pull = 1,
      max.overlaps = Inf,
      max.iter = 50000,
      max.time = 5,
      
      # Keep boxes inside the panel
      xlim = range(sun$date),
      ylim = c(y_lo + 0.3, y_hi - 0.3),
      
      # Connectors: coloured like the label, with an
      # arrowhead at the anchor point
      min.segment.length = 0,
      segment.size = 0.4 * lw,
      arrow = arrow(
        length = unit(0.06 * fs, "inches"),
        type = "closed"
      ),
      
      seed = 123
    ) +
    
    # Axes
    scale_x_date(
      breaks = month_midpoints,
      labels = month.abb,
      limits = range(sun$date),
      expand = expansion(mult = 0.015)
    ) +
    
    scale_y_continuous(
      breaks = y_breaks,
      labels = sprintf("%02d:00", y_breaks %% 24),
      limits = c(y_lo, y_hi),
      expand = expansion(mult = 0.01)
    ) +
    
    scale_color_manual(
      values = c(
        "Sunrise" = col_sunrise,
        "Sunset" = col_sunset,
        "Solar noon" = col_noon,
        "Season" = col_season,
        "DST" = col_dst
      ),
      breaks = c("Sunrise", "Sunset", "Solar noon")
    ) +
    
    labs(
      title = paste(
        "Sunrise and sunset in",
        location, year
      ),
      subtitle = paste0(
        "Local clock time | Fastest daily changes: ",
        smooth_days,
        "-day moving average"
      ),
      x = NULL,
      y = "Local clock time",
      color = NULL
    ) +
    
    coord_cartesian(clip = "off") +
    
    theme_minimal(base_size = 12 * fs) +
    
    theme(
      legend.position = "top",
      legend.key.width = unit(2 * fs, "lines"),
      
      panel.grid.major.x = element_blank(),
      panel.grid.minor.x = element_blank(),
      
      axis.text.x = element_text(size = 11 * fs),
      
      plot.title = element_text(
        face = "bold",
        size = 15 * fs
      ),
      
      plot.margin = margin(12, 15, 12, 15) * fs
    )
}

p <- make_plot(1)

print(p)

# ============================================================
# 12. PRINT EVENT DATES
# ============================================================

cat("\nLOCATION:", location, "\n")
cat("YEAR:", year, "\n\n")

cat("SUNRISE/SUNSET EXTREMA\n")

print(
  extrema %>%
    select(event, date)
)

cat("\nFASTEST DAILY CHANGES\n")

print(
  changes %>%
    select(event, date, rate)
)

cat("\nSOLSTICES AND EQUINOXES\n")

print(
  seasons %>%
    select(event, date)
)

cat("\nDAYLIGHT SAVING TRANSITIONS\n")

print(
  dst %>%
    select(any_of(c("date", "direction")))
)

cat("\nPOLAR NIGHT / MIDNIGHT SUN\n")

if (nrow(polar) > 0) {
  print(polar %>% select(type, start, end, days))
} else {
  cat("None\n")
}

# ============================================================
# 13. EXPORT
# ============================================================

# Larger text in the files: same 16 x 11 in page,
# everything drawn export_scale times bigger.
p_export <- make_plot(export_scale)

# File name without spaces or accents (Kilpisjärvi -> kilpisjarvi)
ascii_name <- location
for (pair in list(c("ä", "a"), c("ö", "o"), c("å", "a"),
                  c("Ä", "A"), c("Ö", "O"), c("Å", "A"))) {
  ascii_name <- gsub(pair[1], pair[2], ascii_name, fixed = TRUE)
}

filename <- paste0(
  gsub(" ", "_", tolower(ascii_name)),
  "_sunrise_sunset_",
  year
)

ggsave(
  paste0(filename, ".png"),
  plot = p_export,
  width = 16,
  height = 11,
  dpi = 300,
  bg = "white"
)

# cairo_pdf embeds fonts properly, so "ä" and the en dash
# in the polar labels print correctly.
ggsave(
  paste0(filename, ".pdf"),
  plot = p_export,
  width = 16,
  height = 11,
  bg = "white",
  device = if (capabilities("cairo")) cairo_pdf else "pdf"
)
