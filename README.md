# Weather / Neil

An Omarchy weather plugin built around the question: **what is today actually going to feel like?**

Current temperature, today's full-day high and low, when the rain starts, the next twelve hours, today plus the next five days, and a quiet sun-and-moon panel. NWS watches and warnings appear when there are any, and stay out of the way when there are not. Uses the active Omarchy palette, spacing, and typography. No radar, API key, pip packages, or separate background service.

![Weather panel with illustrative demo data](preview.png)

## Features

- Current conditions, feels-like temperature, wind direction and gusts, humidity, and dew point.
- **When does the rain start or stop?** From Open-Meteo's 15-minute forecast: "Rain starting in ~20 min", "Snow easing around 4:15 PM". Shown only when it will within the next four hours.
- **Weather alerts (US only).** Active NWS watches, warnings, and advisories appear as a one-line banner at the top of the panel. Open it, or press A, to read what, where, when, and what to do. A warning turns the bar pill the theme's urgent color, and watches and warnings put their glyph in front of it.
- How today compares with yesterday: "5° warmer than yesterday".
- Air quality: the US AQI, or the European index for places in Europe, tinted once it is unhealthy for sensitive groups. Notable pollen is named where Open-Meteo models it (Europe).
- **Raining right now?** In the US, rain, snow, or thunderstorms reported by a nearby National Weather Service station replace the modeled sky in the bar and the panel, so the icon matches the window.
- Today's high and low, and what they will feel like, stay visible even after the warmest part of the day passes.
- The next twelve hours at a glance: temperature, conditions, and rain chance for each, with a faint gauge filling each hour by how much falls.
- Six forecast cards with highs, lows, conditions, rain probability, and how much rain or snow is expected.
- Select a day to inspect its hours in two-hour steps, its rain or snow chance and amount, peak UV index, sunrise, sunset, and daylight duration.
- Optional desktop notifications for new watches and warnings, and for rain or snow about to start.
- The sun moves along its arc through the day, and dims once it has set.
- Drawn moon phase, oriented for your hemisphere, with approximate illumination and days until the next full and new moon.
- Units and the 12- or 24-hour clock follow your system locale by default.
- Saved forecast appears immediately while the next request runs.
- Atomic disk cache, location-specific cache validation, response limits, a 12-second request timeout, and persistent exponential retry backoff.
- Forecast dates follow the location's timezone. A seven-day response leaves room for rollover to the next local day during an outage.
- Stale readings are labeled **last known conditions** and **saved forecast**, and the bar label dims.

## Requirements

An Omarchy installation using the Quickshell plugin runtime, Python 3.9+ with system timezone data, and network access to `https://api.open-meteo.com`, and to `https://air-quality-api.open-meteo.com` for air quality. In the US it also uses `https://api.weather.gov` for station observations and alerts; the forecast works without either. Weather icons are Nerd Font glyphs drawn from the shell font, which is a Nerd Font on a stock Omarchy install.

Waybar-era Omarchy installations are not supported. Omarchy shell APIs can change; version 1.4.1 was validated on Omarchy 4.5.0-3 with Qt 6.12.0. Older shell versions were not re-tested for this release.

## Install from a checkout

```bash
./install.sh
```

The installer links the checkout into `~/.config/omarchy/plugins/neil.weather` and asks the shell to enable it, which adds it to the center of the bar. It does not edit `shell.json` itself, and it leaves other weather plugins and an existing `neil.weather` placement untouched. Running it again is harmless.

If needed, run `omarchy restart shell` after installation. During development, restart the shell after editing QML. As of Omarchy 4.0.4 the shell does not notice edits made through the symlink, and `omarchy-shell shell rescanPlugins` reuses the already-loaded QML.

## Install with the plugin manager

```bash
omarchy plugin add https://github.com/neilofneils404/omarchy-neil-weather.git --enable
```

## Location and units

Uses Omarchy's shared location at `~/.local/state/omarchy/settings/weather.json`. Configure a location with coordinates through Omarchy or its CLI:

```bash
omarchy weather location --set "Your city" latitude,longitude
```

Stored coordinates are required. This plugin does not silently guess your location from your IP address. Coordinates are rounded to two decimal places (about 1 km) before they are sent to Open-Meteo, which is finer than the forecast grid. The same rounded coordinates are sent to the US National Weather Service to find nearby stations. A successful answer, including "not covered", is kept for a month, and in between only station IDs are requested; a failed lookup is retried with the next observation check.

The bar entry in `~/.config/omarchy/shell.json` accepts:

```json
{"id": "neil.weather", "unit": "auto"}
```

`unit` can also be changed from the widget's settings in Omarchy's bar setup:

- `auto` (default) follows your system locale: Fahrenheit and mph in the US, Celsius and mph in the UK, Celsius and km/h elsewhere.
- `imperial` forces Fahrenheit and mph.
- `metric` forces Celsius and km/h.

`wind` sets the wind speed unit on its own: `auto` (default, follows `unit`), `mph`, `km/h`, or `m/s`.

`notify` turns on desktop notifications:

- `off` (default).
- `alerts`: a notification for each new NWS watch or warning. Severe warnings stay on screen. An update to an alert already announced stays quiet unless it is raised, such as a watch becoming a warning. Alerts already active when you switch this on are noted quietly, unless one is a severe warning that needs action now.
- `all`: alerts, plus a notice when rain or snow is about to start within 30 minutes, at most once every two hours.

Clicking a notification opens the panel. Rain and snow amounts follow `unit`: inches with imperial, millimeters and centimeters with metric.

Sunrise, sunset, and the hourly strip use a 12- or 24-hour clock according to your locale.

## Controls

- Left or right click the bar pill: open/close. The panel always opens on today.
- Hover the bar pill: today's high/low, freshness, and any observed precipitation with its age. A dimmed pill means a saved forecast.
- Middle click: force a refresh.
- Click **Refresh** in the popup, or press R: force a refresh.
- Click the alert banner, or press A: read the alert. With more than one, pick another from the list or press `[` / `]`.
- Click a forecast card, use Left/Right (or H/L), or press 1–6: select the day.
- Up/Down (or J/K): scroll the panel when it is taller than the screen.
- Escape or click outside: close.
- Tab: move between Omarchy panels.

## Data and accuracy

Weather comes from [Open-Meteo](https://open-meteo.com/), using its best-match forecast models. Current conditions are modeled weather, not a personal weather-station observation. Data attribution: Open-Meteo, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### Observed precipitation (US only)

A forecast model can say "overcast" while it is raining on you. For locations the US National Weather Service covers, the plugin also reads the latest report from the nearest [NWS](https://www.weather.gov/) observation station, usually an airport, and when that station reports precipitation it wins over the model for *right now*: the bar icon, the current condition, and the **Now** cell of the hourly strip. The panel footer names the station and the age of the report. Forecast hours and days are never altered.

- Only precipitation falling at the station is taken (rain, drizzle, snow, sleet, freezing rain, hail, thunderstorms, with intensity); blowing snow and showers "in the vicinity" are not. A dry station does not override a model that says rain.
- The two nearest stations within 40 km are considered; the second is used when the first has no recent report.
- Reports older than 45 minutes are ignored. The station is re-checked every 5 minutes; reports usually reach the NWS API 10 to 20 minutes after they are taken.
- A station a few kilometres away can miss, or catch, a shower you did not get.

Outside the US there are no NWS stations, so none of this appears and conditions are exactly as modeled. If the NWS is unreachable, the forecast is unaffected. NWS data is in the public domain.

The moon uses a mean synodic cycle calculation anchored to January 6, 2000. Phase, illumination, and next full and new moon timing are **approximate**, and labeled accordingly. It does not provide moonrise/moonset or a precision astronomical ephemeris. Sun times are supplied by Open-Meteo.

Forecasts refresh every 15 minutes and station observations every 5; the plugin checks once a minute for freshness, timezone rollover, and retry eligibility. The cache and retry state live in `~/.local/state/neil-weather/`, outside the repository. After an extended outage, expired forecast days disappear rather than being relabeled as today.

If the panel reports that the weather helper failed, check that `python3` is on the shell's `PATH`. A message about the weather cache means `~/.local/state/neil-weather/` is not writable.

## Development

```bash
python3 -m unittest discover -s tests -v
node --test tests/model.test.js
qmllint -I /usr/share/omarchy/shell *.qml
```

CI runs the Python tests on 3.9 and 3.13, and the display-logic tests under Node.

`weather.py` handles fetching, validation, caching, station observations, and lunar estimates. `Model.js` holds the display logic (units, clock, icons, wording, sun and moon geometry) as plain functions so it can be tested without a running shell. `Panel.qml` handles the shell lifecycle and state. `WeatherView.qml` is the panel layout; `Metric.qml` and `WeatherText.qml` provide shared styles. There are no third-party Python dependencies.

## Uninstall

Remove `neil.weather` from your bar layout, then remove its directory or symlink under `~/.config/omarchy/plugins/`. The project checkout and shared Omarchy location remain untouched. Optionally remove `~/.local/state/neil-weather/` to clear its cache.

## Changes

See [CHANGELOG.md](CHANGELOG.md).

## License

MIT. The bar/popup integration is adapted from Omarchy; see [LICENSE](LICENSE) and [NOTICE](NOTICE).

### Native QML regression check

On an Omarchy development desktop, run `python scripts/smoke-qml.py`. This
loads the actual QML in a hidden Quickshell instance with disposable state and
a stub weather helper. It detects color/binding failures without fetching live
weather or modifying the running desktop. Python and JavaScript tests cover
the real backend separately.
