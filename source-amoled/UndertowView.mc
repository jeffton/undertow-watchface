import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  private const CENTER as Number = 195;
  private const BUBBLE_WIDTH as Number = 33;
  private const MIDDLE as Number = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
  private const LEFT as Number = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
  private var models as IModelsRepository;
  private var graph as ForecastPlot = new ForecastPlot();
  private var clockFont as FontResource = WatchUi.loadResource(Rez.Fonts.TideClock) as FontResource;
  private var sleepFont as FontResource = WatchUi.loadResource(Rez.Fonts.TideSleep) as FontResource;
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
    dc.setAntiAlias(true);
    dc.setColor(Tide.WHITE, Graphics.COLOR_BLACK);
    dc.clear();
    if (sleeping || mode == System.DISPLAY_MODE_LOW_POWER) {
      drawSleep(dc);
      return;
    }
    drawProgress(dc);
    drawStatus(dc);
    drawVitals(dc);
    drawClock(dc, clockFont, 174, 140, 6, Tide.WHITE, Tide.FOAM);
    if (models.dayModel.alarm) {
      Tide.alarm(dc, 335, 119);
    }
    Tide.ink(dc, Tide.FOAM, 2);
    dc.drawText(335, 160, Graphics.FONT_SMALL, models.secondModel.seconds, MIDDLE);
    drawWeather(dc);
    var now = models.forecastTime();
    graph.draw(dc, models.weatherModel, now);
    drawConditions(dc, now);
    drawActivity(dc);
  }

  private function drawSleep(dc as Dc) as Void {
    var y = models.secondModel.clockTime.min % 2 == 0 ? 108 : 212;
    var date = models.dayModel.date;
    var dateOffset = BUBBLE_WIDTH + 14;
    var left = CENTER - (dc.getTextWidthInPixels(date, Graphics.FONT_TINY) + dateOffset) / 2;
    drawNotifications(dc, left, y, true);
    Tide.ink(dc, 0x789BA8, 1);
    dc.drawText(left + dateOffset, y, Graphics.FONT_TINY, date, LEFT);
    drawClock(dc, sleepFont, CENTER, y + 55, 3, 0xADBBC6, 0x5CBBB2);
  }

  private function drawClock(dc as Dc, font as FontResource, x as Number, y as Number,
                             radius as Number, hours as Number, minutes as Number) as Void {
    var time = models.secondModel.clockTime;
    var gap = 2 * radius;
    Tide.ink(dc, hours, 1);
    dc.drawText(x - gap, y, font, time.hour.format("%02d"), Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    Tide.ink(dc, minutes, 1);
    dc.drawText(x + gap, y, font, time.min.format("%02d"), LEFT);
    dc.fillCircle(x, y - 3 * radius, radius);
    dc.fillCircle(x, y + 3 * radius, radius);
  }

  private function drawProgress(dc as Dc) as Void {
    var minute = models.minuteModel;
    drawGauge(dc, 144, minute.bodyBattery, Tide.FOAM);
    drawGauge(dc, -36, minute.stress, Tide.stressColor(minute.stress));
  }

  private function drawGauge(dc as Dc, start as Number, value as Numeric?, color as Number) as Void {
    Tide.ink(dc, Tide.TRACK, 6);
    dc.drawArc(CENTER, CENTER, 187, Graphics.ARC_COUNTER_CLOCKWISE, start, start + 72);
    if (value != null && value > 0) {
      Tide.ink(dc, color, 6);
      dc.drawArc(CENTER, CENTER, 187, Graphics.ARC_COUNTER_CLOCKWISE, start, start + Utils.scaleValue(value, 100, 72));
    }
  }

  private function drawStatus(dc as Dc) as Void {
    drawNotifications(dc, 103, 34, false);
    drawSteps(dc, models.minuteModel.steps);
    var battery = Math.round(System.getSystemStats().battery).toNumber();
    Tide.ink(dc, battery <= 15 ? Tide.SUN : Tide.FOAM, 2);
    dc.drawRoundedRectangle(256, 29, 23, 12, 3);
    dc.fillRectangle(281, 33, 2, 5);
    dc.fillRectangle(259, 32, Utils.scaleValue(battery, 100, 17), 6);
  }

  private function drawSteps(dc as Dc, steps as DailyWeekly) as Void {
    if (steps.goal <= 0) {
      return;
    }
    Tide.shoe(dc, 160, 34);
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var segments = 10;
    var spacing = 6;
    var width = segments * spacing;
    var fill = completed > 0 && remainder == 0 ? width : Utils.scaleValue(remainder, steps.goal, width);
    Tide.ink(dc, completed > 0 ? 0x3278A0 : Tide.TRACK, 1);
    dc.fillRoundedRectangle(179, 30, width, 9, 3);
    if (fill > 0) {
      Tide.ink(dc, Tide.FOAM, 1);
      dc.fillRoundedRectangle(179, 30, fill, 9, 3);
    }
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < segments; i++) {
      dc.fillRectangle(179 + spacing * i, 30, 1, 9);
    }
    Tide.ink(dc, Tide.FOAM, 1);
    for (var j = 0; j < completed && j < segments; j++) {
      dc.fillCircle(182 + spacing * j, 44, 2);
    }
  }

  private function drawNotifications(dc as Dc, x as Number, y as Number, dim as Boolean) as Void {
    var second = models.secondModel;
    var color = second.isPhoneConnected ? (dim ? 0x5CBBB2 : Tide.FOAM) : Tide.SUN;
    Tide.ink(dc, color, 2);
    dc.fillRoundedRectangle(x, y - 12, BUBBLE_WIDTH, 24, 6);
    dc.fillPolygon([[x + 7, y + 10], [x + 7, y + 18], [x + 18, y + 10]]);
    Tide.ink(dc, Graphics.COLOR_BLACK, 2);
    dc.drawText(x + BUBBLE_WIDTH / 2, y, Graphics.FONT_XTINY,
      second.doNotDisturb ? "-" : second.notificationCount.toString(), MIDDLE);
  }

  private function drawVitals(dc as Dc) as Void {
    var minute = models.minuteModel;
    Tide.ink(dc, Tide.FOAM, 2);
    Tide.bolt(dc, 70, 70);
    Tide.ink(dc, Tide.WHITE, 2);
    dc.drawText(84, 70, Graphics.FONT_TINY, minute.bodyBattery == null ? "--" : minute.bodyBattery.toString(), LEFT);
    dc.drawText(CENTER, 70, Graphics.FONT_TINY, models.dayModel.date, MIDDLE);
    Tide.heart(dc, 267, 70, minute.stress);
    Tide.ink(dc, Tide.WHITE, 2);
    dc.drawText(283, 70, Graphics.FONT_TINY, models.secondModel.heartRate, LEFT);
  }

  private function drawWeather(dc as Dc) as Void {
    var weather = models.weatherModel;
    var sea = weather.seaTemperature;
    var water = sea == null ? models.minuteModel.altitude : sea;
    var font = Graphics.FONT_SMALL;
    var text = weather.temperature + weather.windSpeed + water + (sea == null ? "" : weather.waveHeight);
    var icons = 2 + (weather.windDirection == null ? 0 : 1) + (sea != null && weather.waveDirection != null ? 1 : 0);
    var gaps = (sea == null ? 28 : 36) + icons * 26;
    if (dc.getTextWidthInPixels(text, font) + gaps > 344) {
      font = Graphics.FONT_TINY;
    }
    var x = (390 - dc.getTextWidthInPixels(text, font) - gaps) / 2;
    var y = 209;
    Tide.condition(dc, x + 11, y, weather.condition);
    x += 26;
    Tide.ink(dc, Tide.WHITE, 2);
    dc.drawText(x, y, font, weather.temperature, LEFT);
    x += dc.getTextWidthInPixels(weather.temperature, font) + 8;
    var wind = weather.windDirection;
    if (wind != null) {
      Tide.bearing(dc, x + 10, y, wind);
      x += 26;
    }
    dc.drawText(x, y, font, weather.windSpeed, LEFT);
    x += dc.getTextWidthInPixels(weather.windSpeed, font) + 20;
    Tide.ink(dc, Tide.SKY, 2);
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
      x += dc.getTextWidthInPixels(water, font) + 8;
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.bearing(dc, x + 10, y, wave);
        x += 26;
      }
      dc.drawText(x, y, font, weather.waveHeight, LEFT);
    }
  }

  private function drawConditions(dc as Dc, now as Number) as Void {
    var event = models.sunTimes.next(now)[0];
    if (event != null) {
      Tide.sunEvent(dc, 72, 312, models.sunTimes.isSunrise(event) == true);
      dc.drawText(90, 312, Graphics.FONT_XTINY, Utils.formatTimeMoment(event), LEFT);
    }
    var uv = models.weatherModel.uvIndex;
    if (uv != null) {
      Tide.ink(dc, Tide.SUN, 1);
      dc.drawRoundedRectangle(162, 298, 66, 28, 6);
      dc.drawText(CENTER, 312, Graphics.FONT_XTINY, "UV " + uv.toString(), MIDDLE);
    }
    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure != null) {
      Tide.pressure(dc, 278, 313, pressure);
    }
  }

  private function drawActivity(dc as Dc) as Void {
    var minute = models.minuteModel;
    drawActiveMinutes(dc, minute.activeMinutes);
    if (models.dayModel.hasWorkoutToday) {
      Tide.ink(dc, Tide.FOAM, 3);
      dc.drawLine(213, 351, 218, 356);
      dc.drawLine(218, 356, 228, 345);
    }
    Tide.ink(dc, Tide.SLATE, 2);
    dc.drawArc(248, 351, 9, Graphics.ARC_CLOCKWISE, 145, -160);
    dc.fillPolygon([[237, 341], [238, 350], [246, 347]]);
    dc.drawText(262, 351, Graphics.FONT_XTINY, minute.recoveryTime.toString() + "h", LEFT);
  }

  private function drawActiveMinutes(dc as Dc, minutes as DailyWeekly) as Void {
    var goal = minutes.goal;
    if (goal <= 0) {
      return;
    }
    var x = 93;
    var y = 345;
    var width = 112;
    var completed = minutes.weekly / goal;
    var progress = minutes.weekly % goal;
    if (completed > 0 && progress == 0) {
      progress = goal;
    }
    var filled = Utils.scaleValue(progress, goal, width);
    var previous = progress > minutes.daily ? Utils.scaleValue(progress - minutes.daily, goal, width) : 0;
    Tide.ink(dc, Tide.TRACK, 1);
    dc.fillRectangle(x, y, width, 13);
    if (previous > 0) {
      Tide.ink(dc, 0x387EAD, 1);
      dc.fillRectangle(x, y, previous, 13);
    }
    if (filled > previous) {
      Tide.ink(dc, Tide.FOAM, 1);
      dc.fillRectangle(x + previous, y, filled - previous, 13);
    }
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < 7; i++) {
      dc.fillRectangle(x + i * width / 7, y, 2, 13);
    }
    if (completed == 0) {
      var marker = x + models.dayModel.weekday * width / 7;
      var onPace = 7 * progress >= models.dayModel.weekday * goal;
      Tide.ink(dc, onPace ? Tide.FOAM : Tide.SUN, 1);
      dc.fillPolygon([[marker - 5, y - 10], [marker + 5, y - 10], [marker, y - 3]]);
    } else {
      Tide.ink(dc, Tide.SUN, 1);
      for (var j = 0; j < completed && j * 12 + 10 <= width; j++) {
        Tide.star(dc, x + 5 + j * 12, y - 8);
      }
    }
  }
}
