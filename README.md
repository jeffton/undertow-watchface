# Undertow

Garmin watch face for Instinct 2 and Instinct 3 AMOLED 45 mm with weather, ocean data, health and activity tracking.

<p align="center">
  <img src="amoled.png" alt="Instinct 3 AMOLED active display" width="320" />
  <img src="amoled-aod.png" alt="Instinct 3 AMOLED always-on display" width="320" />
</p>

## Features

### Instinct 3 AMOLED 45 mm

The whole 390×390 dial is designed in a unified cel-shaded comic / *ligne claire* style with crisp ink outlines, 3D extrusion shadows and consistent top-left highlights on a restrained Nordic palette: neutral paper white and greys for structure, warm gold for sun and milestones, sea blue for water and energy, and muted sage green for activity.

A subtle minute-tick bezel ring frames the dial. The date sits in a cel-shaded crown plaque above a split upper deck: next sunrise/sunset, UV badge (dark slate when low, climbing through gold, amber, crimson and plum) and daily step bar on the left; inked cel-shaded stress heart (blue ripples for rest, gold bolts for low, orange bolts + sparks for medium, crimson fractured heart for high, slate when missing), live pulse and four sea-blue Body Battery capsules on the right.

Chunky 3D-extruded cel-shaded digits anchor the centre with the seconds and golden alarm bell tucked directly beside the minutes, flanked by the watch battery and a 3D rimmed barometer (red-tipped needle pointing straight up at 1013.25 hPa, 3° clockwise per hPa) on the left and an inked comic speech bubble on the right (dash for Do Not Disturb, amber outline when disconnected).

A framed 12-hour forecast panel spans the middle with three cel-shaded grey cloud strata, a warm stepped golden sunset glow beneath the ink-outlined solar curve, outlined blue rain pillars and whole-hour markers. Dark lines mark missing cloud data; clear skies leave the band empty. The plot is cached in graphics memory until the minute, weather or display mode changes.

Below the forecast sits the inked weather and sea row (breaking wave or snow-capped peaks inland), followed by the cel-shaded weekly intensity bar (deep sage for previous days, luminous sage for today), colour-shifting 3D weekday pace pointer (grey behind, gold on pace) or golden stars, comic speed streaks for a workout today and a segmented 24-hour recovery bar.

Always-On transforms the face into a coloured line-drawing counterpart — hollow outline clock digits, outlined speech bubble and badges, and crisp grey cloud-layer contours alongside the solar curve and rain bars — behind a checkerboard mask that shifts by one pixel each minute so consecutive frames share no lit pixels.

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

The AMOLED clock uses anti-aliased bitmap fonts derived from [Adwaita Sans](https://gitlab.gnome.org/GNOME/adwaita-fonts) (Inter) under the [SIL Open Font License](resources-amoled/fonts/OFL-AdwaitaSans.txt). Regenerate fonts with `python3 scripts/generate-tide.py` and icons with `python3 scripts/generate-assets.py`.

## AI usage
- Most of this watchface is hand-coded (made it before the recent AI explosion)
- Later features have been prompted with Codex & carefully reviewed

