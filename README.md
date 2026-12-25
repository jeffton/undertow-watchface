# Undertow

Garmin watch face for Instinct 2 and Instinct 3 AMOLED 45 mm with weather, ocean data, health and activity tracking.

<p align="center">
  <img src="amoled.png" alt="Instinct 3 AMOLED active display" width="320" />
  <img src="amoled-aod.png" alt="Instinct 3 AMOLED always-on display" width="320" />
</p>

## Features

### Instinct 3 AMOLED 45 mm

The date crowns the round dial above a two-column upper deck built on a restrained Nordic palette: neutral white and greys for structure, warm gold for sun and milestones, muted sea blue for water and energy, and muted sage green for activity. On the left sit the next sunrise or sunset, a UV badge (dark slate when low, shifting through gold, amber, crimson and plum as UV climbs) and a sage daily step capsule (check mark for the first goal, multiplier beyond). On the right sit the shaded stress heart, live pulse and four rounded sea-blue Body Battery capsules (turning amber or crimson when low). Stress keeps Undertow’s own expressive iconography: a calm sea-blue heart with ripples for rest, warm gold with twin lightning bolts for low stress, coral-orange with bolts and sparks for medium, crimson split by a lightning fracture for high, and slate when no reading is available.

The anti-aliased white-and-silver clock anchors the centre with the seconds and golden alarm bell tucked directly beside the minutes, flanked on the left by the watch battery and a brushed-silver barometer disc (straight up at 1013.25 hPa, turning 3° clockwise per hPa), and on the right by a neutral pearl notification bubble (dash for Do Not Disturb, amber outline when disconnected).

A full-width 12-hour forecast spans the middle with three smoothly interpolated grey cloud strata, a warm golden sunset glow beneath the solar curve, soft blue precipitation bars and whole-hour markers. Dark lines mark missing cloud data; clear skies leave the band empty. The plot is cached in graphics memory until the minute, weather or display mode changes.

Below the plot sits the weather and sea row with shaded weather icons, a breaking sea-blue wave (or neutral snow-capped peaks inland) and wind/swell arrows, followed by the weekly intensity strip: deep sage for previous days, luminous sage for today, a colour-shifting weekday pace marker (muted grey behind pace, warm gold on pace) or golden stars for completed weekly goals, tapered sage speed streaks for a workout today, and a cool-grey 24-hour recovery bar.

Always-On preserves the layout and colours with slender digits, a pared-down forecast and outlined badges behind a checkerboard mask that shifts by one pixel each minute so consecutive frames share no lit pixels.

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

