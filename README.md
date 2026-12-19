# Sunrise, sunset, polar night and midnight sun

An interactive single-page app that shows, for any place on Earth and any year:

- **sunrise, sunset and solar noon** in local clock time (daylight saving included), with
  the earliest and latest sunrise and sunset, the fastest daily changes, solstices, equinoxes
  and clock changes marked on the chart
- **civil, nautical and astronomical twilight** as shaded zones
- **polar night and midnight sun** periods, with their start and end dates
- the effect of the **observer's height** (horizon dip) and of **mountains on the horizon**
- the **real horizon traced from elevation data**: first and last direct sun, and the
  days the sun stays behind the fells or above them all night
- **sunrise and sunset directions on the map**, for the solstices and for any day
- **darkness for aurora watching**: hours of dark sky per night, with and without the Moon
- **comparison with a second place**, drawn on the same chart

**Open the app:** https://akihav-utu.github.io/Sunrise_sunset/ (once GitHub Pages is enabled)
or download `index.html` and open it in a browser.

![Sunrise and sunset in Kilpisjärvi, 2026](docs/kilpisjarvi.png)

## Using it

- Search for a place by name, click the map, drag the pin, or type coordinates.
  Presets: Kilpisjärvi, Saana summit, Utsjoki, Nuorgam, Helsinki, Tromsø, Longyearbyen.
- Choose the horizon: **Flat** (standard sea-level horizon, terrain ignored), **Manual**
  (your own height and terrain angle) or **Real terrain** (traced from elevation data,
  with the flat-horizon curves kept as dashed lines for comparison). Real terrain also
  shows a horizon profile with the sun's paths at the solstices and equinox; hovering over
  the main chart draws that day's path.
- Clicking the map looks up the ground elevation and time zone (Open-Meteo). The elevation is
  used as the observer's height above the horizon. That's right on a coast or a summit above
  lowland; in a valley set the height to 0 and enter the surrounding mountains as a
  positive *terrain horizon* angle instead.
- Hover over the chart and the map shows that day's sunrise and sunset directions and
  where the sun is at that moment.
- **Compare…** pins the current place; choose another one and both are drawn together,
  each in its own local time, with day lengths and their difference in the tooltip.
- The **darkness** chart shows the hours per night with the sun below −12° (or −6°/−18°),
  split by whether the Moon is up, and the Moon's phase.
- Hover over the chart to read the date, clock time, twilight zone, sun altitude, and that
  day's sunrise, sunset and day length.
- **Share a view:** the address always holds the current place and settings, so
  *Copy link* gives a link that opens exactly that view, for example
  [Kilpisjärvi 2026 over the real terrain](https://akihav-utu.github.io/Sunrise_sunset/#lat=69.0472&lon=20.7972&place=Kilpisj%C3%A4rvi&year=2026&tz=Europe%2FHelsinki&horizon=terrain).
  Link settings: `lat`, `lon`, `place`, `h` (height, m), `terrain` (°), `year`, `tz`,
  `smooth` (days), `twilight=0`, `horizon=flat|terrain`, `eye` (m, for real terrain),
  `cmp=lat,lon` with `cmpname` and `cmptz` for a comparison, and `dark=-6|-12|-18`.
- Download the chart as SVG or PNG. Resize the chart with the size slider and the panels
  with the divider between them.

## Method

- Solar position: [Astronomy Engine](https://github.com/cosinekitty/astronomy) (VSOP87,
  tested against NOVAS and JPL Horizons to within 1 arcminute), evaluated once a day and
  interpolated. Sunrise and sunset use the Sun's actual radius and parallax for the day.
  Over 2026 the times agree with Astronomy Engine's own rise/set search to a median of
  about 1 second (worst case 0.5 min on days when the sun only grazes the horizon), and with
  the US Naval Observatory to the minute. If Astronomy Engine can't be loaded, the page
  falls back to the low-precision *Astronomical Almanac* formulas (about 0.1 min typical,
  a few minutes on grazing days; solstices off by up to ~15 min).
- Sunrise and sunset: the sun's centre at altitude
  `h0 = −0.833° − 2.076°·√H/60 + terrain`, where −0.833° covers refraction and the solar
  radius, and the √H term is the dip of the horizon from H metres up.
- Polar night: the sun's altitude at solar noon stays below h0.
  Midnight sun: its altitude at solar midnight stays above h0.
- Real terrain: elevation tiles (Terrarium, AWS Terrain Tiles) at three resolutions out
  to 150 km; the horizon angle is traced every 0.5° of azimuth, allowing for the Earth's
  curvature and terrestrial refraction (k = 0.13). The sun counts as visible when its upper
  edge, raised by atmospheric refraction, clears that horizon.
- Moon: topocentric position from Astronomy Engine every hour, interpolated; it counts as
  up above −0.8°. Its phase is the illuminated fraction at local solar midnight.
- Twilight: civil 0 to −6°, nautical −6 to −12°, astronomical −12 to −18° (standard limits,
  independent of the height setting).

Everything is computed in the browser; the only network requests are for map tiles,
place search, elevation and time zone.

## R scripts

The app grew out of these scripts (in [`R/`](R)):

- `sunrise_sunset.R` — the annotated sunrise/sunset chart for Helsinki, Lucky Lake or
  Kilpisjärvi, saved as PNG and PDF. Needs `suncalc`, `lubridate`, `dplyr`, `ggplot2`,
  `ggrepel` and `zoo`, plus a package providing `astro_seasons()` for the solstice and
  equinox times.
- `polar_periods.R` — polar night and midnight sun dates by latitude, in base R.

## Credits

Created by Aki Havulinna and Claude (Anthropic).

- [Astronomy Engine](https://github.com/cosinekitty/astronomy) © Don Cross (MIT)
- [Leaflet](https://leafletjs.com/) © Volodymyr Agafonkin and contributors (BSD 2-Clause)
- Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL);
  [OpenTopoMap](https://opentopomap.org/) style (CC BY-SA); Esri World Topo Map tiles © Esri and its data providers
- Elevation, time zones and place search: [Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0);
  elevation from the Copernicus DEM GLO-90 (© DLR e.V. 2010–2014 and © Airbus Defence and Space GmbH
  2014–2018, provided under COPERNICUS by the European Union and ESA); place names from
  [GeoNames](https://www.geonames.org/) (CC BY 4.0)
- Terrain horizon: [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) on the AWS Registry
  of Open Data (Mapzen/Tilezen), see their [data attribution](https://github.com/tilezen/joerd/blob/master/docs/attribution.md)
- Fallbacks: [Nominatim](https://nominatim.org/) (© OpenStreetMap contributors, ODbL),
  [OpenTopoData](https://www.opentopodata.org/) (Mapzen terrain dataset), [Open-Elevation](https://open-elevation.com/)

The full list is at the bottom of the app. Results are approximate and not for navigation.

## Licence

[MIT](LICENSE) © 2026 Aki Havulinna
