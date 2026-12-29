# Undertow

Garmin watch face for Instinct 3 AMOLED 45 mm with weather, ocean data, health and activity tracking.

*(The earlier monochrome Instinct 2 version is preserved on the [`instinct2`](../../tree/instinct2) branch.)*

<p align="center">
  <img src="amoled.png" alt="Instinct 3 AMOLED active display" width="320" />
  <img src="amoled-aod.png" alt="Instinct 3 AMOLED always-on display" width="320" />
</p>

## Undertow Light

<p align="center">
  <img src="light.png" alt="Undertow Light active display" width="320" />
  <img src="light-aod.png" alt="Undertow Light always-on display" width="320" />
</p>

In the Connect IQ Store app, open **Undertow → Settings → Look** and select **Undertow** (default) or **Undertow Light**. Phone settings work with [Store-installed betas](https://developer.garmin.com/connect-iq/articles/core-topics/Beta_Apps.html), not sideloaded `.prg` files.

Light pairs a larger clock and date with the current weather and sea row, sunrise or sunset, notifications and phone connection status. Both looks use the same Wake sync, cache and always-on pixel protection.

## Features

The 390×390 dial is designed in a unified cel-shaded comic / *ligne claire* style with crisp ink outlines, 3D extrusion shadows and consistent top-left highlights on a restrained Nordic palette: neutral paper white and greys for structure, warm gold for sun and milestones, sea blue for water and energy, and burnt copper / warm coral for activity.

### 360° Active-Minutes Ring
- Wraps smoothly around the outer edge of the dial in burnt copper (earlier days) and warm coral (today).
- A notched 3D pace chevron straddles the ring at the current weekday marker and flips colour from cool grey (behind pace) to warm gold (on or ahead of pace).
- Logging a workout today places a faceted golden diamond on the leading tip of the active arc.
- Completed weekly goals replace the pace chevron with golden crown stars (1–3 stars, or a star with `4×`+ counter from four goals upward).

### Three Dial Groups
- **Body (top):** a centred stress heart with live pulse directly below (blue ripples for rest, gold bolts for low, orange sparks for medium, fractured crimson for high, slate when missing). Equal-width step and Body Battery bars flank the pulse. The hourglass to the right of the heart shows recovery in 24-hour segments (gold up to 48 h, crimson above 48 h).
- **Time & Status (centre):** crisp date directly above chunky 3D-extruded Space Grotesk clock digits with a centred colon and seconds tucked beside the minutes, flanked on the left by the golden alarm bell stacked above a compact bright-outlined vertical watch battery (sea blue fill, amber ≤25%, crimson ≤15%) and on the right by an inked comic speech bubble aligned with the top of the clock, with a bottom-right tail (shown when notifications are present, hidden at 0, or rendered as a muted empty dashed outline during Do Not Disturb regardless of count; a separate crossed-out phone icon appears below it whenever disconnected).
- **Weather & Ocean (bottom):** frameless 24-hour forecast plot with three cel-shaded grey cloud strata, a warm stepped golden sunset glow beneath the ink-outlined solar curve, outlined blue rain pillars (height for probability, width and depth for hourly amount; a short blue dash for positive amounts without a visible probability), a Windfinder-inspired horizon wind strip hanging directly below the horizon (colour- and height-coded hourly m/s bars plus 8 evenly spaced streamline direction darts snapped to the forecast hour at each position) and 6-hour and midnight accents (dark lines mark missing cloud data; missing wind leaves clean gaps; clear skies leave the band empty; separate active and always-on buffers let the first wake frame reuse the last active plot within the same hour), followed by the weather, wind and sea row (current wind arrow and speed share the same wind-speed colour scale; breaking wave or snow-capped peaks inland) and a centred lower instrument strip combining the clean barometer dial (12-o'clock 1013.25 hPa notch and bold red-tipped needle, 3° clockwise per hPa), next sunrise/sunset and dynamic UV badge (hidden at 0).

### Always-On Display
- Transforms the face into a coloured line-drawing counterpart — slimmer 3D cel-shaded clock digits, outlined ring, watch battery, speech bubble, barometer, recovery dial and badges, plus crisp grey cloud-layer contours alongside the solar curve, rain bars, a 1 px coloured wind-speed contour and 8 directional chevrons — behind a checkerboard mask that shifts by one pixel each minute so consecutive frames share no lit pixels and stay well below the 10% burn-in budget.

### Weather
- Weather & ocean data provided by [YR](https://www.yr.no/) via [Wake Service](https://github.com/jeffton/wake-service)
- The weather row shows available water temperature and wave height independently, or altitude when neither is available. It never substitutes a future hour for missing current conditions.
- The icon beside the temperature follows Wake’s hourly condition, independently of the 24-hour graph. Clear and fair skies show the sun or crescent moon; four partly cloudy variants add increasing cloud cover. A single cloud denotes overcast, stacked clouds heavy low cover, and a high bank with a small lower cloud high cover. Rain, snow/hail, fog and thunder use their own symbols.
- Wake classifies dry skies at 10/30/50/70% total cover as 20/40/60/80. From 90%, low cover ≥70% takes the heavy variant, low and medium cover both <50% the high variant, otherwise ordinary overcast. The watch uses daylight from sunrise inclusive until sunset exclusive, and daytime artwork if either event is unavailable.
- The 24-hour plot starts at the beginning of the current Wake forecast hour and advances once an hour. It uses 48 hourly samples from Wake’s compact response for up to 24 hours of offline buffer. The solar curve can extend beyond available clouds.
- The solar calculation uses UTC, latitude and longitude and the [NOAA apparent-horizon convention](https://gml.noaa.gov/grad/solcalc/calcdetails.html)

### OpenClaw integration
- **Location awareness**: Uses the location stored in [Wake Service](https://github.com/jeffton/wake-service), so that your [OpenClaw](https://openclaw.ai) bot knows where you are.
- **Activity feedback**: Can ping your Wake Service when you save an activity, so that your bot can check stats on Garmin Connect and give feedback. My OpenClaw skill for Garmin Connect is [here](https://github.com/jeffton/garmin-skill), but you can use any available Garmin skill for this.

## Setup

### Wake Service
This watch face relies on [Wake Service](https://github.com/jeffton/wake-service) for weather data, stored location, and OpenClaw integration. Deploy your own instance of the service.

### Configuration
1. Copy the settings template:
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

3. The real `WakeServiceSettings.mc` is in `.gitignore`.

## Compatibility & Assets

Targets `instinct3amoled45mm` (Connect IQ API 5.0.0+). Copy the signed `Undertow.prg` to `GARMIN/APPS` on the watch. Keep a configured binary private: it contains your Wake key.

The display uses anti-aliased bitmap fonts and 3D cel-shaded clock digits derived from [Space Grotesk](https://github.com/floriankarsten/space-grotesk) under the [SIL Open Font License](resources/fonts/OFL-SpaceGrotesk.txt). Regenerate fonts with `python3 scripts/generate-tide.py /path/to/SpaceGrotesk.ttf` and icons with `python3 scripts/generate-assets.py`.

## AI usage
- Most of this watchface is hand-coded (made it before the recent AI explosion)
- Later features have been prompted with Codex & carefully reviewed
