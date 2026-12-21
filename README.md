# Sunrise, sunset, polar night and midnight sun

An interactive single-page app that shows, for any place on Earth and any year:

- **sunrise, sunset and solar noon** in local clock time (daylight saving included), with
  the earliest and latest sunrise and sunset, the fastest daily changes, solstices, equinoxes
  and clock changes marked on the chart
- **civil, nautical and astronomical twilight** as shaded zones
- **polar night and midnight sun** periods, with their start and end dates
- any point on the map: its title names the **nearest place**, e.g. "69.97°N 26.84°E (10 km NW of Utsjoki)",
  or in a town the district it lies in, e.g. "60.21°N 25.15°E (Vuosaari, Helsinki)"
- the effect of the **observer's height** (horizon dip) and of **mountains on the horizon**
- the **real horizon traced from elevation data**: first and last direct sun, and the
  days the sun stays behind the fells or above them all night
- **sunrise and sunset directions on the map**, for the solstices and for any day
- **darkness for aurora watching**: hours of dark sky per night, with and without the Moon
- **English, Finnish and Swedish** (EN · FI · SV, top right; English by default)
- works **offline once loaded and can be installed as an app** on phones and computers
- a **phone layout**: on narrow screens the charts are drawn at the screen's width, so their
  text stays at about 11 px, with fewer labels; *Full chart ↔* shows every label and
  scrolls sideways, and downloads always get the full chart
- a **day length table**, a **daily CSV download** and a **Today** marker

**Open the app:** https://akihav-utu.github.io/Sunrise_sunset/ (once GitHub Pages is enabled)
or download `index.html` and open it in a browser.

![Sunrise and sunset in Kilpisjärvi, 2026](docs/kilpisjarvi.png)

## Using it

- Search for a place by name, click the map, drag the pin, or type coordinates.
  Presets: Kilpisjärvi, Saana summit, Utsjoki, Nuorgam, Helsinki, Tromsø, Longyearbyen.
- Choose the horizon: **Flat** (the default: the standard sea-level horizon used by almanacs
  and USNO, terrain ignored), **Manual**
  (your own height and terrain angle) or **Real terrain** (traced from elevation data,
  with the flat-horizon curves kept as dashed lines for comparison). Real terrain also
  shows a horizon profile with the sun's paths at the solstices and equinox; hovering over
  the main chart draws that day's path.
- Clicking the map looks up the time zone (Open-Meteo). In Manual mode it also uses the
  ground elevation as the observer's height above the horizon. That's right on a coast or a summit above
  lowland; in a valley set the height to 0 and enter the surrounding mountains as a
  positive *terrain horizon* angle instead.
- Hover over the sunrise/sunset chart or the sun's altitude chart and the map shows that
  day's sunrise and sunset directions (and, on the main chart, where the sun is at that
  moment); with real terrain, the horizon panel draws that day's sun path.
- The **darkness** chart shows the hours per night with the sun below −12° (or −6°/−18°),
  split by whether the Moon is up, and the Moon's phase.
- Hover over the chart to read the date, clock time, twilight zone, sun altitude, and that
  day's sunrise, sunset and day length.
- **Share a view:** the address always holds the current place and settings, so
  *Copy link* gives a link that opens exactly that view, for example
  [Kilpisjärvi 2026 over the real terrain](https://akihav-utu.github.io/Sunrise_sunset/#lat=69.0472&lon=20.7972&place=Kilpisj%C3%A4rvi&year=2026&tz=Europe%2FHelsinki&horizon=terrain).
  Link settings: `lat`, `lon`, `place`, `h` (height, m), `terrain` (°), `year`, `tz`,
  `smooth` (days), `twilight=0`, `horizon=flat|manual|terrain`, `h` and `terrain` (Manual only), `eye` (m, for real terrain),
  `dark=-6|-12|-18` and `lang=fi|sv`.
- Download the chart as SVG or PNG, or every day of the year as CSV (sunrise, sunset,
  solar noon, day status such as polar night or midnight sun, day length and the three
  twilights, in local time). The CSV has one header row and repeats the settings (place,
  coordinates, time zone, horizon, heights, h0) as columns, so it opens directly in a
  spreadsheet, R or pandas. Resize the chart with the size slider and the panels
  with the divider between them.

## Method

- Solar position: [Astronomy Engine](https://github.com/cosinekitty/astronomy) (VSOP87,
  tested against NOVAS and JPL Horizons to within 1 arcminute), evaluated once a day and
  interpolated. Sunrise and sunset use the Sun's actual radius and parallax for the day.
  Over 2026 the times agree with Astronomy Engine's own rise/set search to a median of
  about 1 second (worst case about 1.5 min, on a day when the sun only just dips below the
  horizon), and with the US Naval Observatory to the minute. If Astronomy Engine can't be loaded, the page
  falls back to the low-precision *Astronomical Almanac* formulas (about 0.1 min typical,
  a few minutes on grazing days; solstices off by up to ~15 min).
- Sunrise and sunset: the sun's centre at altitude
  `h0 = −0.833° − 2.076°·√H/60 + terrain`, where −0.833° covers refraction and the solar
  radius, and the √H term is the dip of the horizon from H metres up.
- Polar night and midnight sun: the days with neither a sunrise nor a sunset, from the same
  calculation as the times, so the period table and the chart always agree. A day with a
  sunrise but no sunset (or the reverse) at the edge of such a period is kept and shown.
- Real terrain: elevation tiles (Terrarium, AWS Terrain Tiles) at three resolutions out
  to 150 km; the horizon angle is traced every 0.5° of azimuth, allowing for the Earth's
  curvature and terrestrial refraction (k = 0.13). The sun counts as visible when its upper
  edge, raised by atmospheric refraction, clears that horizon. Each day is scanned in
  2-minute steps and every stretch of direct sun is kept: the app reports the first and last
  direct sun, the total time of direct sun, how many times a peak hides it in between, and
  counts "continuous direct sunshine" only when the sun is never behind the terrain all day.
  The app keeps two phenomena apart: the astronomical polar night and midnight sun (over a
  flat horizon) and direct sunshine over the local terrain. In Kilpisjärvi village, 2026, the
  midnight sun lasts 63 days but continuous direct sunshine over the local terrain 0 days.
  Terrain closer than about two tile cells (≈150 m) is not resolved by the data and is
  skipped; from high observers the horizon is traced beyond the sea-horizon distance, up to
  400 km; on a summit the observer stands at least as high as the highest nearby cell, and
  a known ground elevation can be entered (e.g. 8849 m for Everest). A table compares the
  real terrain with a flat sea-level horizon and an open horizon at the observer's height.
  Limitation: refraction is that of sea-level air; on high mountains the thinner air bends
  sunlight less, which may move sunrise and sunset by roughly 1–3 minutes.
- Moon: topocentric position from Astronomy Engine every hour, interpolated; it counts as
  up above −0.8°. Its phase is the illuminated fraction at local solar midnight.
- Twilight: civil 0 to −6°, nautical −6 to −12°, astronomical −12 to −18° (standard limits,
  independent of the height setting).

Everything is computed in the browser; the only network requests are for map tiles,
place search, the nearest place name, elevation and time zone.

## Accuracy

Sunrise, solar noon and sunset compared with the US Naval Observatory (flat horizon, 2026;
USNO rounds to the minute). The same comparison is computed live under *How the height
and horizon are used* in the app.

| Place, date | USNO | This app |
|---|---|---|
| Helsinki, 21 Jun | 03:54 · 13:22 · 22:50 | 03:54:06 · 13:22:02 · 22:49:58 |
| Helsinki, 21 Dec | 09:24 · 12:18 · 15:13 | 09:23:45 · 12:18:16 · 15:12:46 |
| Kilpisjärvi, 20 Mar | 06:37 · 12:44 · 18:54 | 06:36:46 · 12:44:15 · 18:53:51 |
| Utsjoki, 20 Jan | 11:13 · 12:23 · 13:33 | 11:13:12 · 12:22:53 · 13:33:26 |
| Tromsø, 10 May | 02:25 · 12:41 · 23:02 | 02:25:20 · 12:40:33 · 23:02:00 |
| Longyearbyen, 10 Apr | 03:49 · 12:59 · 22:17 | 03:48:52 · 12:58:41 · 22:16:55 |

### Regression tests

[`tests.html`](https://akihav-utu.github.io/Sunrise_sunset/tests.html) runs the app's own
calculations in the browser and checks them: USNO reference times, Astronomy Engine's
rise/set search for seven places over 2026 (within 1 min, 2 min on grazing days), the
period table against the daily times, known polar-period lengths, days with a lone sunrise
or sunset, the date line (Apia, Kiritimati, and an Arctic point at 179.7°W where the polar
periods must fall on the same local dates as the daily times), leap years, clock changes,
terrain intervals with made-up horizons, links and input checks (including a bad value typed
just before the link is written), and the phone layout in a 390 px frame. Open it after changing the code; it needs a
web server (GitHub Pages, or `python3 -m http.server`), not a local file.

## Offline and installing

On the published site the page registers a small service worker (`sw.js`), so after the
first visit it opens and calculates without a network connection, including the terrain
horizon for places already looked at. Maps, place search and new elevation data still need
a connection. Browsers that support it show an *Install app* button.

## R scripts

The app grew out of these scripts (in [`R/`](R)):

- `sunrise_sunset.R` — the annotated sunrise/sunset chart for Helsinki, Lucky Lake or
  Kilpisjärvi, saved as PNG and PDF. Needs `suncalc`, `lubridate`, `dplyr`, `ggplot2`,
  `ggrepel` and `zoo`, plus a package providing `astro_seasons()` for the solstice and
  equinox times.
- `polar_periods.R` — polar night and midnight sun dates by latitude, in base R.

## Credits

Created by Aki Havulinna and Claude (Anthropic). Reviewed by ChatGPT (OpenAI).

Version 1.1, 21 December 2026 (first release 1.0: 19 December 2026). See [CHANGELOG.md](CHANGELOG.md).

- [Astronomy Engine](https://github.com/cosinekitty/astronomy) © Don Cross (MIT)
- [Leaflet](https://leafletjs.com/) © Volodymyr Agafonkin and contributors (BSD 2-Clause)
- Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL);
  [OpenTopoMap](https://opentopomap.org/) style (CC BY-SA); Esri World Topo Map tiles © Esri and its data providers
- Elevation, time zones and place search: [Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0);
  elevation from the Copernicus DEM GLO-90 (© DLR e.V. 2010–2014 and © Airbus Defence and Space GmbH
  2014–2018, provided under COPERNICUS by the European Union and ESA); place names from
  [GeoNames](https://www.geonames.org/) (CC BY 4.0)
- Nearest place to a map point: OpenStreetMap data (© OpenStreetMap contributors, ODbL) via
  [Nominatim](https://nominatim.org/) (town districts; at most one request a second),
  [Photon](https://photon.komoot.io/) by komoot (nearest village or town) and, only if Photon
  doesn't answer, the [Overpass API](https://overpass-api.de/). Answers are cached.
- Terrain horizon: [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) on the AWS Registry
  of Open Data (Mapzen/Tilezen), see their [data attribution](https://github.com/tilezen/joerd/blob/master/docs/attribution.md)
- Fallbacks: [Nominatim](https://nominatim.org/) (© OpenStreetMap contributors, ODbL),
  [OpenTopoData](https://www.opentopodata.org/) (Mapzen terrain dataset), [Open-Elevation](https://open-elevation.com/)

The full list is at the bottom of the app. Results are approximate and not for navigation.

## Licence

[MIT](LICENSE) © 2026 Aki Havulinna
