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
    drawHeader(dc, now, dim);
    drawVitals(dc, dim);
    drawClock(dc, dim);
    drawNotifications(dc, dim);
    graph.draw(dc, models.weatherModel, now, dim);
    drawWeather(dc, dim);
    Training.draw(dc, models, dim);
    if (dim) {
      var phase = models.secondModel.clockTime.min % 2;
      for (var y = 0; y < dc.getHeight(); y += mask.getHeight()) {
        dc.drawBitmap(-phase, y, mask);
      }
    } else {
      drawBarometer(dc);
    }
  }

  private function drawHeader(dc as Dc, now as Number, dim as Boolean) as Void {
    Tide.ink(dc, dim ? Tide.DIM : Tide.WHITE, 2);
    dc.drawText(163, 38, Graphics.FONT_SMALL, models.dayModel.date, MIDDLE);
    var event = models.sunTimes.next(now)[0];
    if (event != null) {
      Tide.ink(dc, dim ? Tide.DUSK : Tide.SUN, 2);
      var time = Utils.formatTimeMoment(event);
      var arrow = 143 - dc.getTextWidthInPixels(time, Graphics.FONT_TINY);
      Tide.sunEvent(dc, arrow, 77, models.sunTimes.isSunrise(event) == true);
      dc.drawText(162, 77, Graphics.FONT_TINY, time, RIGHT);
    }
    var uv = models.weatherModel.uvIndex;
    if (uv != null) {
      Tide.ink(dc, dim ? Tide.DUSK : Tide.SUN, 2);
      if (dim) {
        dc.drawRoundedRectangle(177, 61, 43, 31, 6);
      } else {
        dc.fillRoundedRectangle(177, 61, 43, 31, 6);
        Tide.ink(dc, Graphics.COLOR_BLACK, 1);
      }
      dc.drawText(198, 77, Graphics.FONT_TINY, uv.toString(), MIDDLE);
    }
    drawSteps(dc, models.minuteModel.steps, dim);
    if (!dim) {
      var battery = Math.round(System.getSystemStats().battery).toNumber();
      Tide.ink(dc, battery <= 15 ? Tide.SUN : Tide.SLATE, 2);
      dc.drawRoundedRectangle(205, 103, 23, 12, 3);
      dc.fillRectangle(230, 107, 2, 5);
      dc.fillRectangle(208, 106, Utils.scaleValue(battery, 100, 17), 6);
    }
  }

  private function drawSteps(dc as Dc, steps as DailyWeekly, dim as Boolean) as Void {
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var width = 116;
    var fill = completed > 0 && remainder == 0 ? width : Utils.scaleValue(remainder, steps.goal, width);
    Tide.ink(dc, dim ? Tide.DIM : Tide.SLATE, 2);
    for (var i = 0; i < width; i += 8) {
      dc.fillRectangle(44 + i, 107, 4, 4);
    }
    Tide.ink(dc, dim ? Tide.MIST : Tide.FOAM, 3);
    if (fill > 0) {
      dc.fillRectangle(44, 106, fill, 6);
    }
    if (completed == 1) {
      dc.drawLine(169, 109, 174, 114);
      dc.drawLine(174, 114, 184, 104);
    } else if (completed > 1) {
      dc.drawText(181, 109, Graphics.FONT_XTINY, completed.toString() + "×", MIDDLE);
    }
  }

  private function drawVitals(dc as Dc, dim as Boolean) as Void {
    var x = 289;
    var y = 89;
    var minute = models.minuteModel;
    var energy = minute.bodyBattery;
    if (!dim) {
      Tide.ink(dc, Tide.TRACK, 8);
      dc.drawCircle(x, y, 42);
    }
    if (energy != null && energy > 0) {
      Tide.ink(dc, dim ? Tide.MIST : Tide.FOAM, dim ? 3 : 8);
      if (energy == 100) {
        dc.drawCircle(x, y, 42);
      } else {
        dc.drawArc(x, y, 42, Graphics.ARC_CLOCKWISE, 90, 90 - Utils.scaleValue(energy, 100, 360));
      }
    }
    Tide.heart(dc, x, y - 15, minute.stress, dim);
    Tide.ink(dc, dim ? Tide.DIM : Tide.WHITE, 1);
    dc.drawText(x, y + 17, Graphics.FONT_TINY, models.secondModel.heartRate, MIDDLE);
  }

  private function drawClock(dc as Dc, dim as Boolean) as Void {
    var time = models.secondModel.clockTime;
    var font = dim ? sleepFont : clockFont;
    var x = 127;
    var y = 171;
    Tide.ink(dc, dim ? 0xDFE8ED : Tide.WHITE, 1);
    dc.drawText(x - 10, y, font, time.hour.toString(), RIGHT);
    Tide.ink(dc, dim ? 0x6CE1CF : Tide.FOAM, 1);
    dc.drawText(x + 10, y, font, time.min.format("%02d"), LEFT);
    dc.fillCircle(x, y - 17, dim ? 4 : 6);
    dc.fillCircle(x, y + 17, dim ? 4 : 6);
    if (models.dayModel.alarm) {
      Tide.ink(dc, dim ? Tide.DIM : Tide.SLATE, 2);
      Tide.alarm(dc, 260, 161);
    }
    if (!dim) {
      Tide.ink(dc, Tide.WHITE, 1);
      dc.drawText(260, 198, Graphics.FONT_SMALL, models.secondModel.seconds, MIDDLE);
    }
  }

  private function drawNotifications(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    var color = second.isPhoneConnected ? (dim ? Tide.MIST : Tide.FOAM) : (dim ? Tide.DUSK : Tide.SUN);
    Tide.ink(dc, color, 3);
    if (dim || !second.isPhoneConnected) {
      dc.drawRoundedRectangle(299, 159, 61, 47, 13);
      Tide.ink(dc, Graphics.COLOR_BLACK, 5);
      dc.drawLine(342, 206, 351, 206);
      Tide.ink(dc, color, 3);
      dc.drawLine(340, 206, 364, 215);
      dc.drawLine(364, 215, 356, 201);
    } else {
      dc.fillRoundedRectangle(299, 159, 61, 47, 13);
      dc.fillPolygon([[335, 203], [365, 216], [353, 188]]);
      Tide.ink(dc, Graphics.COLOR_BLACK, 2);
    }
    dc.drawText(329, 182, Graphics.FONT_SMALL,
      second.doNotDisturb ? "-" : second.notificationCount.toString(), MIDDLE);
  }

  private function drawBarometer(dc as Dc) as Void {
    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure != null) {
      Tide.pressure(dc, 329, 250, pressure);
    }
  }

  private function drawWeather(dc as Dc, dim as Boolean) as Void {
    var weather = models.weatherModel;
    var sea = weather.seaTemperature;
    var water = sea == null ? models.minuteModel.altitude : sea;
    var text = weather.temperature + weather.windSpeed + water + (sea == null ? "" : weather.waveHeight);
    var condition = weather.condition;
    var icon = condition != null && (condition.equals("fog") || condition.equals("snow") ||
      condition.equals("hail") || condition.equals("thunder") || condition.equals("light rain") ||
      condition.equals("rain") || condition.equals("heavy rain"));
    var icons = (icon ? 2 : 1) + (weather.windDirection == null ? 0 : 1) + (sea != null && weather.waveDirection != null ? 1 : 0);
    var gaps = (sea == null ? 24 : 30) + icons * 26;
    var font = Graphics.FONT_TINY;
    if (dc.getTextWidthInPixels(text, font) + gaps > 290) {
      font = Graphics.FONT_XTINY;
    }
    var x = (390 - dc.getTextWidthInPixels(text, font) - gaps) / 2;
    var y = 303;
    Tide.ink(dc, dim ? Tide.DIM : Tide.WHITE, 2);
    if (icon) {
      Tide.condition(dc, x + 11, y, condition as String, dim);
      x += 26;
      Tide.ink(dc, dim ? Tide.DIM : Tide.WHITE, 2);
    }
    dc.drawText(x, y, font, weather.temperature, LEFT);
    x += dc.getTextWidthInPixels(weather.temperature, font) + 6;
    var wind = weather.windDirection;
    if (wind != null) {
      Tide.bearing(dc, x + 10, y, wind);
      x += 26;
    }
    dc.drawText(x, y, font, weather.windSpeed, LEFT);
    x += dc.getTextWidthInPixels(weather.windSpeed, font) + 18;
    Tide.ink(dc, dim ? Tide.DIM : Tide.SKY, 2);
    if (sea == null) {
      dc.drawLine(x, y + 7, x + 11, y - 9);
      dc.drawLine(x + 11, y - 9, x + 22, y + 7);
      dc.drawLine(x + 22, y + 7, x, y + 7);
    } else {
      Tide.wave(dc, x + 10, y);
    }
    x += 26;
    dc.drawText(x, y, font, water, LEFT);
    if (sea != null) {
      x += dc.getTextWidthInPixels(water, font) + 6;
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.bearing(dc, x + 10, y, wave);
        x += 26;
      }
      dc.drawText(x, y, font, weather.waveHeight, LEFT);
    }
  }
}
