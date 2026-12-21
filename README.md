# Undertow

Garmin watchface for Instinct 2 with weather, ocean data, plenty of stats and a bit of OpenClaw integration.

<p align="center">
  <img src="screenshot.png" alt="Undertow watchface screenshot" style="width: 100%; max-width: 640px; height: auto;" />
</p>

## Features

### The basics
- Partial updates every second for seconds, heart rate & notifications
- Date, next sun event, UV badge and step-goal progress bar above the clock; alarm above seconds; graph, weather and activity below

### Weather
- Weather & ocean data provided by [YR](https://www.yr.no/) via [Wake Service](https://github.com/jeffton/wake-service)
- Ocean data falls back to altitude display when far from the ocean
- The weather row shows fog, rain, snow or thunder when forecast.
- The 128×24-pixel graph shows the next 12 hours from the current time. Three solid bands show high, middle and low cloud cover by thickness (zigzag marks missing data; empty means clear). The sun's altitude, from the apparent horizon to the local summer-solstice noon height, is drawn with a hatched fill and a 2-pixel white line over a 6-pixel black stroke. Hourly precipitation probability bars (2-pixel white core with 2-pixel black outline) render in the top layer from the bottom of the graph.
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

- Built for Garmin Instinct 2 (176x176 display). Should be trivial to add support for other Instinct models with the same resolution. Other Garmin watches would require reworking the view as everything is drawn in black and white at fixed coordinates.

## AI usage
- Most of this watchface is hand-coded (made it before the recent AI explosion)
- Later features have been prompted with Codex & carefully reviewed

