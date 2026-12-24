# Undertow

Garmin watch face for Instinct 2 and Instinct 3 AMOLED 45 mm with weather, ocean data, health and activity tracking.

<p align="center">
  <img src="amoled.png" alt="Instinct 3 AMOLED active display" width="320" />
  <img src="amoled-aod.png" alt="Instinct 3 AMOLED always-on display" width="320" />
</p>

## Features

### Instinct 3 AMOLED 45 mm

The segmented bar beside the shoe tracks the daily step goal. Each dot underneath marks a completed goal. The left arc and bolt show Body Battery. The right arc shows stress and matches the heart colour. An amber notification bubble means the phone is disconnected.

The seven-part bar at the bottom tracks weekly intensity minutes. Blue shows earlier days and turquoise shows today. The triangle marks the target for the day: turquoise when on pace, amber when behind. Each completed weekly goal earns a star, and the bar continues into the next goal. The check mark indicates a saved workout today; the hours show recovery time.

The 12-hour plot shows cloud cover at three altitudes (continuous slate bands), precipitation probability (blue bars) and the sun’s height (gold). Each tick is one hour. The barometer points straight up at 1013.25 hPa; each tick marks 10 hPa. The graph lives in graphics memory and updates once per minute or when new weather arrives.

Always-On shows the notification count and date above the time. The entire display alternates between two non-overlapping positions each minute.

### Instinct 2

<img src="screenshot.png" alt="The monochrome Instinct 2 layout" width="560" />

- Partial updates every second for seconds, heart rate & notifications
- Date, next sun event, UV badge and step-goal progress bar above the clock; alarm above seconds; graph, weather and activity below

### Weather
- Weather & ocean data provided by [YR](https://www.yr.no/) via [Wake Service](https://github.com/jeffton/wake-service)
- Ocean data falls back to altitude display when far from the ocean
- The weather row shows fog, rain, snow or thunder when forecast.
- The Instinct 2’s 128×24-pixel graph shows the next 12 hours from the current time. Three solid bands show high, middle and low cloud cover by thickness (zigzag marks missing data; empty means clear). The sun's altitude, from the apparent horizon to the local summer-solstice noon height, is drawn with a hatched fill and a 2-pixel white line over a 6-pixel black stroke. Hourly precipitation probability bars (2-pixel white core with 2-pixel black outline) render in the top layer from the bottom of the graph.
- The graph uses the location and 16 hourly samples cached from Wake’s compact response. Each sample covers its timestamp through the next whole hour. The solar curve can extend beyond the available clouds.
- The solar calculation uses UTC, latitude and longitude and the [NOAA apparent-horizon convention](https://gml.noaa.gov/grad/solcalc/calcdetails.html).

### OpenClaw integration
- **Location awareness**: Uses the location stored in [Wake Service](https://github.com/jeffton/wake-service), so that your [OpenClaw](https://openclaw.ai) bot knows where you are.
- **Activity feedback**: Can ping your Wake Service when you save an activity, so that your bot can check stats on Garmin Connect and give feedback. My OpenClaw skill for Garmin Connect is [here](https://github.com/jeffton/garmin-skill), but you can use any available Garmin skill for this.

## Setup

### Wake Service
This watch face relies on [Wake Service](https://github.com/jeffton/wake-service) for weather data, stored location, and OpenClaw integration. Deploy your own instance of the service.

### Watchface configuration

1. Copy the template file:
   ```bash
   cp source/background/WakeServiceSettings.mc.template source/background/WakeServiceSettings.mc
   ```

2. Edit `WakeServiceSettings.mc` with your values:
   ```monkey-c
   module WakeServiceSettings {
     const URL = "https://your-wake-service.example.com/sync";
     const API_KEY = "your-full-api-key-here";
   }
   ```

3. The real `WakeServiceSettings.mc` is in .gitignore


## Compatibility

`monkey.jungle` selects `source-instinct2/` for the monochrome 176×176 watch and `source-amoled/` for `instinct3amoled45mm`. The models and Wake background service are shared. Copy the signed `Undertow.prg` for your model to `GARMIN/APPS` on the watch. Keep a configured binary private: it contains your Wake key.

The AMOLED clock uses bitmap fonts derived from [Saira Semi Condensed](https://github.com/google/fonts/tree/main/ofl/sairasemicondensed) under the [SIL Open Font License](resources-amoled/fonts/OFL-Saira.txt). Regenerate them with `python3 scripts/generate-tide.py /path/to/sairasemicondensed`.

## AI usage
- Most of this watchface is hand-coded (made it before the recent AI explosion)
- Later features have been prompted with Codex & carefully reviewed

