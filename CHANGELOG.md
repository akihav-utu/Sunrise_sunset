# Changelog

## 1.1.0 — 21 December 2026

### Real terrain view
- Two phenomena, named apart: the **astronomical** polar night and midnight sun (over a flat
  horizon), and **direct sunshine over the local terrain** ("no direct sunshine",
  "continuous direct sunshine"). Mountains can block direct sunshine even when the sun is
  above the astronomical horizon. Kilpisjärvi 2026: midnight sun 63 days, continuous direct
  sunshine over the local terrain 0 days. The summary shows both as labelled groups; the
  period table, chart labels, tooltips, the three-horizon table and the CSV use the same names
  (CSV statuses `no_direct_sunshine`, `continuous_direct_sunshine`,
  `direct_sunshine_part_of_day`).
- New table **Three horizons compared**: the equinoxes, solstices and today, and the polar
  night / midnight sun periods, side by side for a flat sea-level horizon, an open horizon at
  the observer's height, and the real terrain.
- The sun's altitude chart shows the terrain horizon toward the noon and the midnight sun.

### Summits and ridges
- Terrain closer than about two elevation-tile cells (≈150 m) is no longer taken as horizon:
  the tiles don't resolve it, and on sharp summits and crater rims (Everest, Kilimanjaro) it
  showed up as phantom walls.
- From high up the horizon is traced further, just beyond the sea-horizon distance and up to
  400 km (coarser tiles far away). With the old 150 km limit the plains around Kilimanjaro
  looked lower than they are, which made the terrain sunrise about a minute too early.
- On a summit, the observer stands at least as high as the highest nearby tile cell.
- New **Ground elevation** box for Real terrain: empty takes the height from the tiles; a known
  height (8849 m for Everest) can be entered. The Saana preset and peaks found by the place
  search fill it in. It is kept in shared links (`ground=`).

### Known limitation added
- Refraction is that of sea-level air; the horizon trace ends at 400 km. On high mountains the thinner air bends sunlight less,
  which may move sunrise and sunset by roughly 1–3 minutes.

## 1.0.0 — 19 December 2026 (first release)

The first published version of **Sunrise & Sunset**:
<https://akihav-utu.github.io/Sunrise_sunset/>

Created by Aki Havulinna and Claude (Anthropic). Reviewed by ChatGPT (OpenAI) in three
rounds (initial review, follow-up and final regression review); the final review found no
blocking problems and recommended the app for ordinary use.

### What it does

- Pick any place on the map, by search or by coordinates; points without a name get the
  nearest place ("10 km NW of Utsjoki") or their town district ("Vuosaari, Helsinki").
- Sunrise, sunset and solar noon for every day of a year, in local clock time with clock
  changes, with civil, nautical and astronomical twilight as shaded zones.
- Polar night and midnight sun periods, the sun's altitude through the year, and the
  earliest/latest and fastest-changing times.
- Three horizons: flat (the almanac standard, default), manual height and terrain angle,
  or the real horizon traced from elevation data, with first and last direct sun, total
  time of direct sun and how often the terrain hides it.
- Darkness for aurora watching, split by whether the Moon is up, with Moon phases.
- Sun directions on the map, shareable links, CSV/SVG/PNG downloads.
- English, Finnish and Swedish; phone layout; works offline once loaded and installs as an app.
- Solar and lunar positions from Astronomy Engine; times agree with the US Naval
  Observatory to the minute.

### Corrections from the reviews

- Links always keep the horizon mode; invalid values are refused and never reach the link,
  Share or downloads.
- Days follow the local calendar date also across the date line (Samoa, Kiribati, Chukotka),
  for times, polar periods and terrain periods alike.
- A sunrise without a sunset (or the reverse) is kept; polar periods come from the same
  calculation as the daily times.
- Terrain: every stretch of direct sun is counted; "sun all night" only when the sun is never
  hidden.
- Phone layout with readable chart text, touch dragging and a sideways-scrolling full chart.
- CSV: one header row, day status, settings as columns.
- Time zone looked up for typed coordinates; nautical time on the open sea.
- Place-name lookup uses few requests, with a cache and fallbacks between services.
- `tests.html`: 52 automated checks, all passing.

### Known limitations

- Near-horizon refraction varies with the weather, so real sunrise and sunset can differ by
  a minute or more, especially on grazing days at high latitudes.
- The real-terrain horizon depends on the resolution of the elevation tiles.
- Place names come from free public services that can be slow or temporarily unavailable.
