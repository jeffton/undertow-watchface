import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  private const MIDDLE as Number = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
  private const LEFT as Number = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
  private const RIGHT as Number = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
  private var models as IModelsRepository;
  private var icons as Icons = new Icons();
  private var graph as ForecastPlot = new ForecastPlot();
  private var clockFont as FontResource = WatchUi.loadResource(Rez.Fonts.TideClock) as FontResource;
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

  private function drawCrown(dc as Dc, now as Number, dim as Boolean) as Void {
    Tide.ink(dc, Tide.PEARL, 2);
    dc.drawText(195, 34, Graphics.FONT_SMALL, models.dayModel.date, MIDDLE);
    var event = models.sunTimes.next(now)[0];
    var uvX = 148;
    if (event != null) {
      var sunIcon = icons.sun.get(models.sunTimes.isSunrise(event) == true ? Rez.Drawables.SunRise : Rez.Drawables.SunSet);
      dc.drawBitmap(62, 63, sunIcon);
      Tide.ink(dc, Tide.SUN, 2);
      var time = Utils.formatTimeMoment(event);
      dc.drawText(87, 73, Graphics.FONT_TINY, time, LEFT);
      uvX = 87 + dc.getTextWidthInPixels(time, Graphics.FONT_TINY) + 6;
    }
    var uv = models.weatherModel.uvIndex;
    if (uv != null) {
      if (dim) {
        Tide.ink(dc, Tide.uvDimColor(uv), 2);
        dc.drawRoundedRectangle(uvX, 60, 34, 26, 8);
      } else {
        Tide.ink(dc, Tide.uvColor(uv), 2);
        dc.fillRoundedRectangle(uvX, 60, 34, 26, 8);
        Tide.ink(dc, Tide.uvTextColor(uv), 1);
      }
      dc.drawText(uvX + 17, 73, Graphics.FONT_TINY, uv.toString(), MIDDLE);
    }
    drawSteps(dc, models.minuteModel.steps, dim);
  }

  private function drawSteps(dc as Dc, steps as DailyWeekly, dim as Boolean) as Void {
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var width = 96;
    var top = dim ? 96 : 95;
    var height = dim ? 4 : 7;
    var radius = height / 2;
    var fill = completed > 0 && remainder == 0 ? width : Utils.scaleValue(remainder, steps.goal, width);
    if (!dim) {
      Tide.ink(dc, Tide.TRACK, 1);
      dc.fillRoundedRectangle(64, top, width, height, radius);
    }
    Tide.ink(dc, Tide.SAGE, 2);
    if (fill > 0) {
      dc.setClip(64, top, fill, height);
      dc.fillRoundedRectangle(64, top, width, height, radius);
      dc.clearClip();
    }
    if (completed == 1) {
      dc.drawLine(166, 97, 170, 101);
      dc.drawLine(170, 101, 178, 93);
    } else if (completed > 1) {
      dc.drawText(166, 97, Graphics.FONT_XTINY, completed.toString() + "×", LEFT);
    }
  }

  private function drawVitals(dc as Dc, dim as Boolean) as Void {
    var minute = models.minuteModel;
    dc.drawBitmap(204, 58, icons.stressBitmap(minute.stress));
    Tide.ink(dc, Tide.WHITE, 1);
    dc.drawText(273, 73, Graphics.FONT_SMALL, models.secondModel.heartRate.toString(), LEFT);
    drawBodyBattery(dc, minute.bodyBattery, dim);
  }

  private function drawBodyBattery(dc as Dc, energy as Number?, dim as Boolean) as Void {
    var color = Tide.energyColor(energy);
    dc.drawBitmap(207, 90, icons.boltBitmap(energy));
    var left = 223;
    var segW = 22;
    var gap = 4;
    var top = dim ? 96 : 95;
    var height = dim ? 4 : 7;
    var radius = height / 2;
    for (var i = 0; i < 4; i++) {
      var sx = left + i * (segW + gap);
      if (!dim) {
        Tide.ink(dc, Tide.TRACK, 1);
        dc.fillRoundedRectangle(sx, top, segW, height, radius);
      }
      if (energy != null && energy > i * 25) {
        var part = energy - i * 25;
        if (part > 25) {
          part = 25;
        }
        var fill = Utils.scaleValue(part, 25, segW);
        if (fill > 0) {
          dc.setClip(sx, top, fill, height);
          Tide.ink(dc, color, 1);
          dc.fillRoundedRectangle(sx, top, segW, height, radius);
          dc.clearClip();
        }
      }
    }
  }

  private function drawLeftFlank(dc as Dc) as Void {
    var battery = Math.round(System.getSystemStats().battery).toNumber();
    var fillColor = battery <= 15 ? Tide.CRIMSON : battery <= 25 ? Tide.AMBER : Tide.PEARL;
    Tide.ink(dc, Tide.MUTED, 2);
    dc.drawRoundedRectangle(30, 120, 24, 12, 4);
    dc.fillRoundedRectangle(54, 123, 3, 6, 1);
    var charge = Utils.scaleValue(battery, 100, 18);
    if (charge > 0) {
      Tide.ink(dc, fillColor, 1);
      dc.fillRoundedRectangle(33, 123, charge, 6, 2);
    }

    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure != null) {
      dc.drawBitmap(20, 143, icons.barometer.get(Rez.Drawables.BarometerDial));
      Tide.pressureNeedle(dc, 42, 165, pressure);
    }
  }

  private function drawClock(dc as Dc, dim as Boolean) as Void {
    var time = models.secondModel.clockTime;
    var font = dim ? sleepFont : clockFont;
    var hourText = time.hour.toString();
    var minText = time.min.format("%02d");
    var x = time.hour < 10 ? 155 : 178;
    var y = 155;
    Tide.ink(dc, Tide.WHITE, 1);
    dc.drawText(x - 7, y, font, hourText, RIGHT);
    Tide.ink(dc, Tide.SILVER, 1);
    dc.drawText(x + 7, y, font, minText, LEFT);
    Tide.ink(dc, Tide.MUTED, 1);
    dc.fillCircle(x, y - 15, dim ? 3 : 4);
    dc.fillCircle(x, y + 15, dim ? 3 : 4);
    var secLeft = x + 7 + dc.getTextWidthInPixels(minText, font) + 4;
    var secCenter = secLeft + 14;
    if (models.dayModel.alarm) {
      dc.drawBitmap(secCenter - 9, 142, icons.alarm.get(Rez.Drawables.Alarm));
    }
    if (!dim) {
      Tide.ink(dc, Tide.SILVER, 1);
      dc.drawText(secCenter, 182, Graphics.FONT_SMALL, models.secondModel.seconds, MIDDLE);
    }
  }

  private function drawNotifications(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    var color = second.isPhoneConnected ? (dim ? Tide.SILVER : Tide.PEARL) : Tide.AMBER;
    Tide.ink(dc, color, 2);
    if (dim || !second.isPhoneConnected) {
      dc.drawRoundedRectangle(322, 148, 48, 34, 12);
      Tide.ink(dc, Graphics.COLOR_BLACK, 4);
      dc.drawLine(354, 182, 362, 182);
      Tide.ink(dc, color, 2);
      dc.drawLine(353, 182, 368, 189);
      dc.drawLine(368, 189, 363, 178);
      Tide.ink(dc, second.isPhoneConnected ? Tide.WHITE : Tide.AMBER, 1);
    } else {
      dc.fillRoundedRectangle(322, 148, 48, 34, 12);
      dc.fillPolygon([[350, 179], [368, 189], [362, 171]]);
      Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    }
    dc.drawText(346, 165, Graphics.FONT_SMALL,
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
    var y = 291;
    if (weatherIcon != null) {
      dc.drawBitmap(x - 2, y - 12, weatherIcon);
      x += 27;
    }
    Tide.ink(dc, Tide.WHITE, 2);
    dc.drawText(x, y, font, weather.temperature, LEFT);
    x += dc.getTextWidthInPixels(weather.temperature, font) + 6;
    var wind = weather.windDirection;
    if (wind != null) {
      Tide.ink(dc, Tide.SILVER, 1);
      Tide.bearing(dc, x + 9, y, wind);
      x += 24;
    }
    Tide.ink(dc, Tide.PEARL, 2);
    dc.drawText(x, y, font, weather.windSpeed, LEFT);
    x += dc.getTextWidthInPixels(weather.windSpeed, font) + 18;
    var seaIcon = icons.sea.get(sea == null ? Rez.Drawables.Mountains : Rez.Drawables.SeaWave);
    dc.drawBitmap(x - 2, y - 11, seaIcon);
    x += 27;
    Tide.ink(dc, sea == null ? Tide.SILVER : Tide.SEA, 2);
    dc.drawText(x, y, font, water, LEFT);
    if (sea != null) {
      x += dc.getTextWidthInPixels(water, font) + 6;
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.ink(dc, Tide.SEA_SOFT, 1);
        Tide.bearing(dc, x + 9, y, wave);
        x += 24;
      }
      Tide.ink(dc, Tide.SEA, 2);
      dc.drawText(x, y, font, weather.waveHeight, LEFT);
    }
  }
}
