import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  private const MIDDLE as Number = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
  private const LEFT as Number = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
  private var models as IModelsRepository;
  private var icons as Icons = new Icons();
  private var graph as ForecastPlot = new ForecastPlot();
  private var sleepFont as FontResource = WatchUi.loadResource(Rez.Fonts.TideSleep) as FontResource;
  private var mask as BitmapResource = WatchUi.loadResource(Rez.Drawables.SleepMask) as BitmapResource;
  private var sleeping as Boolean = false;

  (:debug)
  function initialize() {
    WatchFace.initialize();
    models = new DemoModelsRepository() as IModelsRepository;
  }

  (:release)
  function initialize() {
    WatchFace.initialize();
    models = new ModelsRepository() as IModelsRepository;
  }

  function onWeatherUpdated(data as Dictionary) as Void {
    models.onWeatherUpdated(data);
    WatchUi.requestUpdate();
  }

  function onEnterSleep() as Void {
    sleeping = true;
  }

  function onExitSleep() as Void {
    sleeping = false;
  }

  function onUpdate(dc as Dc) as Void {
    models.updateModels();
    var mode = System.getDisplayMode();
    if (mode == System.DISPLAY_MODE_OFF) {
      return;
    }
    var dim = sleeping || mode == System.DISPLAY_MODE_LOW_POWER;
    var now = models.forecastTime();
    dc.setAntiAlias(true);
    dc.setColor(Tide.WHITE, Graphics.COLOR_BLACK);
    dc.clear();
    if (!dim) {
      drawDialFrame(dc);
    }
    drawCrown(dc, now, dim);
    drawVitals(dc, dim);
    drawClock(dc, dim);
    drawNotifications(dc, dim);
    graph.draw(dc, models.weatherModel, now, dim);
    drawWeather(dc);
    Training.draw(dc, models, icons, dim);
    if (dim) {
      var phase = models.secondModel.clockTime.min % 2;
      for (var y = 0; y < dc.getHeight(); y += mask.getHeight()) {
        dc.drawBitmap(-phase, y, mask);
      }
    } else {
      drawLeftFlank(dc);
    }
  }

  private function drawDialFrame(dc as Dc) as Void {
    Tide.ink(dc, 0x262C33, 2);
    dc.drawCircle(195, 195, 189);
    for (var i = 1; i < 12; i++) {
      var angle = Math.toRadians(i * 30);
      var dx = Math.sin(angle);
      var dy = -Math.cos(angle);
      var major = (i % 3 == 0);
      var inner = major ? 180.0 : 183.5;
      Tide.ink(dc, major ? 0x5E6874 : 0x38404A, major ? 3 : 2);
      dc.drawLine(195 + inner * dx, 195 + inner * dy, 195 + 188.5 * dx, 195 + 188.5 * dy);
    }
  }

  private function drawCrown(dc as Dc, now as Number, dim as Boolean) as Void {
    var date = models.dayModel.date;
    var plaqueW = dc.getTextWidthInPixels(date, Graphics.FONT_TINY) + 26;
    if (plaqueW < 96) {
      plaqueW = 96;
    } else if (plaqueW > 136) {
      plaqueW = 136;
    }
    var plaqueX = 195 - plaqueW / 2;
    if (dim) {
      Tide.ink(dc, Tide.RIM, 1);
      dc.drawRoundedRectangle(plaqueX, 19, plaqueW, 27, 11);
    } else {
      Tide.drawCelPanel(dc, plaqueX, 19, plaqueW, 27, 11, Tide.PANEL, Tide.RIM, 2, 2);
    }
    Tide.ink(dc, Tide.PAPER, 2);
    dc.drawText(195, 32, Graphics.FONT_TINY, date, MIDDLE);

    if (!dim) {
      Tide.ink(dc, 0x2D343D, 2);
      dc.drawLine(196, 58, 196, 100);
    }

    var event = models.sunTimes.next(now)[0];
    var uvX = 148;
    if (event != null) {
      var sunIcon = icons.sun.get(models.sunTimes.isSunrise(event) == true ? Rez.Drawables.SunRise : Rez.Drawables.SunSet);
      dc.drawBitmap(62, 62, sunIcon);
      Tide.ink(dc, Tide.SUN, 2);
      var time = Utils.formatTimeMoment(event);
      dc.drawText(88, 73, Graphics.FONT_TINY, time, LEFT);
      uvX = 88 + dc.getTextWidthInPixels(time, Graphics.FONT_TINY) + 4;
    }
    var uv = models.weatherModel.uvIndex;
    if (uv != null) {
      var uvW = 32;
      if (dim) {
        Tide.ink(dc, Tide.uvDimColor(uv), 2);
        dc.drawRoundedRectangle(uvX, 60, uvW, 25, 8);
      } else {
        Tide.ink(dc, Tide.DROP, 1);
        dc.fillRoundedRectangle(uvX + 2, 62, uvW, 25, 8);
        Tide.ink(dc, Tide.uvColor(uv), 1);
        dc.fillRoundedRectangle(uvX, 60, uvW, 25, 8);
        dc.setClip(uvX + 2, 61, uvW - 4, 5);
        Tide.ink(dc, Tide.uvHighlight(uv), 1);
        dc.fillRoundedRectangle(uvX + 1, 61, uvW - 2, 23, 7);
        dc.clearClip();
        Tide.ink(dc, Tide.INK, 2);
        dc.drawRoundedRectangle(uvX, 60, uvW, 25, 8);
        Tide.ink(dc, Tide.uvTextColor(uv), 1);
      }
      dc.drawText(uvX + uvW / 2, 73, Graphics.FONT_TINY, uv.toString(), MIDDLE);
    }
    drawSteps(dc, models.minuteModel.steps, dim);
  }

  private function drawSteps(dc as Dc, steps as DailyWeekly, dim as Boolean) as Void {
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var width = 94;
    var left = 64;
    var top = dim ? 94 : 92;
    var height = dim ? 5 : 9;
    var radius = height / 2;
    var fill = completed > 0 && remainder == 0 ? width : Utils.scaleValue(remainder, steps.goal, width);
    if (!dim) {
      Tide.drawCelPanel(dc, left, top, width, height, radius, Tide.TRACK, Tide.RIM, 2, 2);
    } else {
      Tide.ink(dc, Tide.RIM, 1);
      dc.drawRoundedRectangle(left, top, width, height, radius);
    }
    if (fill > 2) {
      var pad = dim ? 1 : 2;
      var inH = height - pad * 2;
      var inR = inH / 2;
      dc.setClip(left + pad, top + pad, fill - pad, inH);
      Tide.ink(dc, Tide.SAGE, 1);
      dc.fillRoundedRectangle(left + pad, top + pad, width - pad * 2, inH, inR);
      if (!dim) {
        dc.setClip(left + pad, top + pad, fill - pad, 2);
        Tide.ink(dc, Tide.SAGE_HI, 1);
        dc.fillRoundedRectangle(left + pad, top + pad, width - pad * 2, inH, inR);
      }
      dc.clearClip();
    }
    Tide.ink(dc, Tide.SAGE_HI, 2);
    if (completed == 1) {
      dc.drawLine(164, 96, 168, 100);
      dc.drawLine(168, 100, 176, 92);
    } else if (completed > 1) {
      dc.drawText(164, 96, Graphics.FONT_XTINY, completed.toString() + "×", LEFT);
    }
  }

  private function drawVitals(dc as Dc, dim as Boolean) as Void {
    var minute = models.minuteModel;
    dc.drawBitmap(203, 58, icons.stressBitmap(minute.stress));
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(271, 73, Graphics.FONT_SMALL, models.secondModel.heartRate.toString(), LEFT);
    drawBodyBattery(dc, minute.bodyBattery, dim);
  }

  private function drawBodyBattery(dc as Dc, energy as Number?, dim as Boolean) as Void {
    var color = Tide.energyColor(energy);
    var hi = Tide.energyHighlight(energy);
    dc.drawBitmap(203, 87, icons.boltBitmap(energy));
    var left = 221;
    var segW = 22;
    var gap = 4;
    var top = dim ? 94 : 92;
    var height = dim ? 5 : 9;
    var radius = height / 2;
    for (var i = 0; i < 4; i++) {
      var sx = left + i * (segW + gap);
      if (!dim) {
        Tide.drawCelPanel(dc, sx, top, segW, height, radius, Tide.TRACK, Tide.RIM, 1, 2);
      } else {
        Tide.ink(dc, Tide.RIM, 1);
        dc.drawRoundedRectangle(sx, top, segW, height, radius);
      }
      if (energy != null && energy > i * 25) {
        var part = energy - i * 25;
        if (part > 25) {
          part = 25;
        }
        var fill = Utils.scaleValue(part, 25, segW);
        var pad = dim ? 1 : 2;
        var inH = height - pad * 2;
        var inR = inH / 2;
        if (fill > pad) {
          dc.setClip(sx + pad, top + pad, fill - pad, inH);
          Tide.ink(dc, color, 1);
          dc.fillRoundedRectangle(sx + pad, top + pad, segW - pad * 2, inH, inR);
          if (!dim) {
            dc.setClip(sx + pad, top + pad, fill - pad, 2);
            Tide.ink(dc, hi, 1);
            dc.fillRoundedRectangle(sx + pad, top + pad, segW - pad * 2, inH, inR);
          }
          dc.clearClip();
        }
      }
    }
  }

  private function drawLeftFlank(dc as Dc) as Void {
    var battery = Math.round(System.getSystemStats().battery).toNumber();
    var fillColor = battery <= 15 ? Tide.CRIMSON : battery <= 25 ? Tide.AMBER : Tide.PEARL;
    var hiColor = battery <= 15 ? 0xFF8898 : battery <= 25 ? 0xFFCC78 : Tide.WHITE;
    Tide.drawCelPanel(dc, 28, 114, 26, 14, 4, Tide.TRACK, Tide.RIM, 2, 2);
    Tide.ink(dc, Tide.RIM, 1);
    dc.fillRoundedRectangle(54, 117, 5, 8, 2);
    Tide.ink(dc, Tide.INK, 1);
    dc.drawRoundedRectangle(54, 117, 5, 8, 2);
    var charge = Utils.scaleValue(battery, 100, 20);
    if (charge > 0) {
      Tide.ink(dc, fillColor, 1);
      dc.fillRoundedRectangle(31, 117, charge, 8, 2);
      Tide.ink(dc, hiColor, 1);
      dc.fillRectangle(32, 118, charge > 2 ? charge - 2 : charge, 2);
    }

    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure != null) {
      dc.drawBitmap(18, 138, icons.barometer.get(Rez.Drawables.BarometerDial));
      Tide.pressureNeedle(dc, 41, 161, pressure);
    }
  }

  private function drawClock(dc as Dc, dim as Boolean) as Void {
    var time = models.secondModel.clockTime;
    var twoDigitHour = time.hour >= 10;
    var step = 41;
    var topY = 117;
    var colonX = twoDigitHour ? 168 : 158;
    var minStart = colonX + 6;
    var secCenter = minStart + step + 46 + 11;

    if (dim) {
      var cy = topY + 38;
      Tide.ink(dc, Tide.PAPER, 1);
      if (twoDigitHour) {
        dc.drawText(colonX - 6 - step - 23, cy, sleepFont, (time.hour / 10).toString(), MIDDLE);
      }
      dc.drawText(colonX - 6 - 23, cy, sleepFont, (time.hour % 10).toString(), MIDDLE);
      Tide.ink(dc, Tide.SILVER, 1);
      dc.drawText(minStart + 23, cy, sleepFont, (time.min / 10).toString(), MIDDLE);
      dc.drawText(minStart + step + 23, cy, sleepFont, (time.min % 10).toString(), MIDDLE);
      Tide.ink(dc, Tide.SILVER, 1);
      dc.drawCircle(colonX, cy - 15, 4);
      dc.drawCircle(colonX, cy + 15, 4);
    } else {
      if (twoDigitHour) {
        dc.drawBitmap(colonX - 6 - step - 46, topY, icons.hourDigit(icons.h0, time.hour / 10));
      }
      dc.drawBitmap(colonX - 6 - 46, topY, icons.hourDigit(icons.h1, time.hour % 10));
      dc.drawBitmap(minStart, topY, icons.minDigit(icons.m0, time.min / 10));
      dc.drawBitmap(minStart + step, topY, icons.minDigit(icons.m1, time.min % 10));
      drawCelColon(dc, colonX, topY + 36);
    }

    if (models.dayModel.alarm) {
      dc.drawBitmap(secCenter - 10, 136, icons.alarm.get(Rez.Drawables.Alarm));
    }
    if (!dim) {
      var secText = models.secondModel.seconds;
      Tide.ink(dc, Tide.DROP, 1);
      dc.drawText(secCenter + 2, 179, Graphics.FONT_SMALL, secText, MIDDLE);
      Tide.ink(dc, Tide.PAPER, 1);
      dc.drawText(secCenter, 177, Graphics.FONT_SMALL, secText, MIDDLE);
    }
  }

  private function drawCelColon(dc as Dc, x as Number, y as Number) as Void {
    for (var i = -1; i <= 1; i += 2) {
      var dy = y + i * 15;
      Tide.ink(dc, Tide.DROP, 1);
      dc.fillCircle(x + 2, dy + 2, 5);
      Tide.ink(dc, Tide.INK, 1);
      dc.fillCircle(x, dy, 5);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillCircle(x, dy, 3);
      Tide.ink(dc, Tide.WHITE, 1);
      dc.fillCircle(x - 1, dy - 1, 1);
    }
  }

  private function drawNotifications(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    dc.drawBitmap(314, 141, icons.notifBitmap(second.isPhoneConnected, dim));
    var textColor = dim || !second.isPhoneConnected
      ? (second.isPhoneConnected ? Tide.PAPER : Tide.AMBER)
      : Tide.INK;
    Tide.ink(dc, textColor, 1);
    dc.drawText(342, 159, Graphics.FONT_SMALL,
      second.doNotDisturb ? "-" : second.notificationCount.toString(), MIDDLE);
  }

  private function drawWeather(dc as Dc) as Void {
    var weather = models.weatherModel;
    var sea = weather.seaTemperature;
    var water = sea == null ? models.minuteModel.altitude : sea;
    var text = weather.temperature + weather.windSpeed + water + (sea == null ? "" : weather.waveHeight);
    var weatherIcon = icons.weatherBitmap(weather.condition);
    var icon = weatherIcon != null;
    var iconsCount = (icon ? 2 : 1) + (weather.windDirection == null ? 0 : 1) + (sea != null && weather.waveDirection != null ? 1 : 0);
    var gaps = (sea == null ? 24 : 30) + iconsCount * 26;
    var font = Graphics.FONT_TINY;
    if (dc.getTextWidthInPixels(text, font) + gaps > 296) {
      font = Graphics.FONT_XTINY;
    }
    var x = (390 - dc.getTextWidthInPixels(text, font) - gaps) / 2;
    var y = 292;
    if (weatherIcon != null) {
      dc.drawBitmap(x - 3, y - 12, weatherIcon);
      x += 28;
    }
    Tide.ink(dc, Tide.PAPER, 2);
    dc.drawText(x, y, font, weather.temperature, LEFT);
    x += dc.getTextWidthInPixels(weather.temperature, font) + 6;
    var wind = weather.windDirection;
    if (wind != null) {
      Tide.bearing(dc, x + 9, y, wind, Tide.PEARL);
      x += 24;
    }
    Tide.ink(dc, Tide.SILVER, 2);
    dc.drawText(x, y, font, weather.windSpeed, LEFT);
    x += dc.getTextWidthInPixels(weather.windSpeed, font) + 16;
    var seaIcon = icons.sea.get(sea == null ? Rez.Drawables.Mountains : Rez.Drawables.SeaWave);
    dc.drawBitmap(x - 3, y - 12, seaIcon);
    x += 28;
    Tide.ink(dc, sea == null ? Tide.SILVER : Tide.SEA_HI, 2);
    dc.drawText(x, y, font, water, LEFT);
    if (sea != null) {
      x += dc.getTextWidthInPixels(water, font) + 6;
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.bearing(dc, x + 9, y, wave, Tide.SEA);
        x += 24;
      }
      Tide.ink(dc, Tide.SEA_HI, 2);
      dc.drawText(x, y, font, weather.waveHeight, LEFT);
    }
  }
}
