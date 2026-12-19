import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  var models as IModelsRepository;
  var bitmaps as Bitmaps;
  var previousSecond as SecondModel?;
  private var daylight as DaylightGraph = new DaylightGraph();

  private const SECONDS_X as Number = 106;
  private const SECONDS_Y as Number = 70;
  private const SECONDS_WIDTH as Number = 19;
  private const SECONDS_HEIGHT as Number = 16;
  private const PULSE_X as Number = 129;
  private const PULSE_Y as Number = 32;
  private const PULSE_WIDTH as Number = 31;
  private const PULSE_HEIGHT as Number = 20;
  private const NOTIFICATIONS_X as Number = 133;
  private const NOTIFICATIONS_Y as Number = 77;
  private const NOTIFICATIONS_WIDTH as Number = 32;
  private const NOTIFICATIONS_HEIGHT as Number = 28;

  private var clockFont as FontResource = WatchUi.loadResource(Rez.Fonts.HorisontClock) as FontResource;
  private var goalFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont13) as FontResource;
  private var secondsFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont14) as FontResource;
  private var textFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont15) as FontResource;
  private var compactFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont16) as FontResource;
  private var numberFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont18) as FontResource;
  private var notificationFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont19) as FontResource;

  (:debug)
  function initialize() {
    WatchFace.initialize();
    bitmaps = new Bitmaps();
    models = new DemoModelsRepository() as IModelsRepository;
  }

  (:release)
  function initialize() {
    WatchFace.initialize();
    bitmaps = new Bitmaps();
    models = new ModelsRepository() as IModelsRepository;
  }

  function onWeatherUpdated(data as Dictionary) as Void {
    models.onWeatherUpdated(data);
    WatchUi.requestUpdate();
  }

  function onUpdate(dc as Dc) as Void {
    models.updateModels();
    dc.setClip(0, 0, 176, 176);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    dc.clear();
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

    var now = models.forecastTime();
    var weather = models.weatherModel;
    var sun = weather.sun;
    drawHeader(dc);
    drawSunTimesAndBadges(dc, weather, now);
    daylight.draw(dc, weather, now);
    drawBarometer(dc);
    drawWeather(dc, weather, sun == null || sun.height(now) >= 0);
    drawStatus(dc);
    drawWater(dc, weather);
    drawRecoveryTime(dc);
    drawActiveMinutes(dc);
    drawActivityCount(dc);
    drawSubScreen(dc);
    drawNotifications(dc);
    previousSecond = models.secondModel;
  }

  function onPartialUpdate(dc as Dc) as Void {
    if (!models.updateModelsPartial()) {
      return;
    }
    var previous = previousSecond;
    var current = models.secondModel;
    previousSecond = current;
    dc.setClip(SECONDS_X, SECONDS_Y, SECONDS_WIDTH, SECONDS_HEIGHT);
    drawSeconds(dc);
    if (previous == null || !current.heartRate.equals(previous.heartRate)) {
      dc.setClip(PULSE_X, PULSE_Y, PULSE_WIDTH, PULSE_HEIGHT);
      drawPulse(dc);
    }
    if (previous == null || current.notificationsChanged(previous)) {
      dc.setClip(NOTIFICATIONS_X, NOTIFICATIONS_Y, NOTIFICATIONS_WIDTH, NOTIFICATIONS_HEIGHT);
      drawNotifications(dc);
    }
  }

  private function drawHeader(dc as Dc) as Void {
    var date = models.dayModel.date;
    var dateFont = dc.getTextWidthInPixels(date, textFont) > 55 ? secondsFont : textFont;
    dc.drawText(16, dateFont == textFont ? 18 : 20, dateFont, date, Graphics.TEXT_JUSTIFY_LEFT);
    drawSteps(dc);
    var time = models.secondModel.clockTime;
    dc.drawText(time.hour < 10 ? 35 : 14, 42, clockFont,
        Utils.formatTime(time.hour, time.min), Graphics.TEXT_JUSTIFY_LEFT);
    drawSeconds(dc);
  }

  private function drawSeconds(dc as Dc) as Void {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(SECONDS_X, SECONDS_Y, SECONDS_WIDTH, SECONDS_HEIGHT);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(SECONDS_X + 1, SECONDS_Y - 1, secondsFont, models.secondModel.seconds, Graphics.TEXT_JUSTIFY_LEFT);
  }

  private function drawSteps(dc as Dc) as Void {
    var steps = models.minuteModel.steps;
    var completed = steps.daily / steps.goal;
    var angle = Utils.scaleValue(steps.daily % steps.goal, steps.goal, 360);
    var x = completed == 0 ? 87 : 86;
    var y = completed == 0 ? 28 : 29;
    if (angle > 0) {
      var radius = completed < 2 ? 7 : 10;
      dc.setPenWidth(completed < 2 ? 8 : 3);
      if (angle == 360) {
        dc.drawCircle(x, y, radius);
      } else {
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, 90, 90 - angle);
      }
    }
    if (completed == 0) {
      dc.drawBitmap(x - 8, y - 8, bitmaps.getBitmap(Bitmaps.STEPS, Rez.Drawables.steps));
    } else if (completed == 1) {
      dc.drawBitmap(x - 9, y - 8, bitmaps.getBitmap(Bitmaps.CHECK, Rez.Drawables.check));
    } else {
      var label = completed.toString() + (completed < 10 ? "×" : "");
      var left = x - (dc.getTextWidthInPixels(label, goalFont) + 1) / 2;
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          dc.drawText(left + dx, y - 6 + dy, goalFont, label, Graphics.TEXT_JUSTIFY_LEFT);
        }
      }
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.drawText(left, y - 6, goalFont, label, Graphics.TEXT_JUSTIFY_LEFT);
    }
  }

  private function drawWeather(dc as Dc, weather as WeatherModel, isDaytime as Boolean) as Void {
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    drawWeatherCondition(dc, isDaytime);
    var air = weather.temperature;
    var font = air.length() >= 4 ? compactFont : numberFont;
    dc.drawText(74, 111, font, air, Graphics.TEXT_JUSTIFY_LEFT);
    var wind = weather.windSpeed;
    var compact = wind.length() >= 3;
    font = compact ? textFont : numberFont;
    var width = dc.getTextWidthInPixels(wind, font);
    var shift = width < 24 ? (24 - width) / 2 : 0;
    var x = 143 - width - (shift > 7 ? 7 : shift);
    dc.drawText(x, compact ? 108 : 111, font, wind, Graphics.TEXT_JUSTIFY_LEFT);
    drawBearing(dc, x - 9, 118, 6, weather.windDirection);
  }

  private function drawStatus(dc as Dc) as Void {
    dc.drawBitmap(145, 112, bitmaps.getBitmap(Bitmaps.BATTERY, Rez.Drawables.battery));
    var level = Utils.scaleValue(models.minuteModel.battery, 100, 10);
    if (level > 0) {
      dc.fillRectangle(148, 115, level, 5);
    }
    if (models.dayModel.alarm) {
      dc.drawBitmap(165, 113, bitmaps.getBitmap(Bitmaps.ALARM, Rez.Drawables.alarm));
    }
  }

  private function drawSunTimesAndBadges(dc as Dc, weather as WeatherModel, now as Number) as Void {
    var uv = weather.uvIndex;
    var rain = weather.precipitation;
    var showUv = uv != null && uv > 0;
    var showRain = rain != null && rain >= 80;
    var events = models.sunTimes.next(now);
    drawSunTime(dc, 5, events[0]);
    if (showUv) {
      dc.drawBitmap(62, 88, bitmaps.getBitmap(Bitmaps.UV, Rez.Drawables.uv));
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      dc.drawText(uv >= 10 ? 63 : 68, 88, compactFont, uv, Graphics.TEXT_JUSTIFY_LEFT);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }
    if (showRain) {
      dc.drawBitmap(showUv ? 88 : 68, 91, bitmaps.getBitmap(Bitmaps.UMBRELLA, Rez.Drawables.umbrella));
    } else if (!showUv && events[1] != null) {
      drawSunTime(dc, 57, events[1]);
    }
  }

  private function drawSunTime(dc as Dc, x as Number, event as Toybox.Time.Moment?) as Void {
    dc.drawText(x + 10, 83, textFont, Utils.formatTimeMoment(event), Graphics.TEXT_JUSTIFY_LEFT);
    if (event != null) {
      var up = models.sunTimes.isSunrise(event);
      dc.fillRectangle(x + 3, up ? 90 : 95, 3, 2);
      dc.fillRectangle(x + 1, up ? 92 : 93, 7, 2);
      dc.fillRectangle(x, up ? 94 : 91, 9, 2);
    }
  }

  private function drawWeatherCondition(dc as Dc, isDaytime as Boolean) as Void {
    var x = 54;
    var y = 109;

    var conditionValue = self.models.weatherModel.condition;
    if (conditionValue == null) {
      return;
    }

    var condition = conditionValue as String;
    var overlay = getCloudOverlayBitmap(condition);
    var useSunOrMoon = overlay != null || condition.equals("clear") || condition.equals("fair");
    var base = useSunOrMoon
      ? (isDaytime ? Rez.Drawables.weatherSun : Rez.Drawables.weatherMoon)
      : getWeatherBitmap(condition);

    dc.drawBitmap(x, y, bitmaps.weather.getBitmap(base));
    if (overlay != null) {
      dc.drawBitmap(x, y, bitmaps.overlay.getBitmap(overlay));
    }
  }

  private function getCloudOverlayBitmap(condition as String) as ResourceId? {
    switch (condition) {
      case "partly cloudy":
      case "partly cloudy 40":
        return Rez.Drawables.weatherCloud40;
      case "partly cloudy 20":
        return Rez.Drawables.weatherCloud20;
      case "partly cloudy 60":
        return Rez.Drawables.weatherCloud60;
      case "partly cloudy 80":
        return Rez.Drawables.weatherCloud80;
    }
    return null;
  }

  private function getWeatherBitmap(condition as String) as ResourceId {
    switch (condition) {
      case "heavy clouds":
        return Rez.Drawables.weatherCloudyLow;
      case "high clouds":
        return Rez.Drawables.weatherCloudyHigh;
      case "light rain":
        return Rez.Drawables.weatherRainLight;
      case "rain":
        return Rez.Drawables.weatherRain;
      case "thunder":
        return Rez.Drawables.weatherThunder;
      case "snow":
      case "hail":
        return Rez.Drawables.weatherSnow;
      case "fog":
        return Rez.Drawables.weatherFog;
      default:
        return Rez.Drawables.weatherCloud;
    }
  }

  private function drawBearing(dc as Dc, x as Number, y as Number, r as Number, bearing as Numeric?) as Void {
    if (bearing == null) {
      return;
    }
    var angle = Math.toRadians(bearing + 180);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    var tailX = x - Math.round(r * dx);
    var tailY = y - Math.round(r * dy);
    var stepX = dy.abs() >= dx.abs() ? 1 : 0;
    var stepY = stepX == 0 ? -1 : 0;
    dc.setPenWidth(1);
    dc.drawLine(tailX, tailY, x, y);
    dc.drawLine(tailX + stepX, tailY + stepY, x + stepX, y + stepY);
    dc.fillPolygon([
      [x + Math.round(r * dx), y + Math.round(r * dy)],
      [x + Math.round(-dx + (r - 1) * dy), y + Math.round(-dy - (r - 1) * dx)],
      [x + Math.round(-dx - (r - 1) * dy), y + Math.round(-dy + (r - 1) * dx)]
    ]);
  }

  private function drawBarometer(dc as Dc) as Void {
    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure == null) {
      return;
    }
    dc.drawBitmap(106, 88, bitmaps.getBitmap(Bitmaps.BAROMETER, Rez.Drawables.barometer));
    var degrees = 3 * (pressure - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillPolygon([
      [114 + Math.round(8 * dx), 96 + Math.round(8 * dy)],
      [114 + Math.round(-4.24 * dx + 2.2 * dy), 96 + Math.round(-4.24 * dy - 2.2 * dx)],
      [114 + Math.round(-4.24 * dx - 2.2 * dy), 96 + Math.round(-4.24 * dy + 2.2 * dx)]
    ]);
  }

  private function drawWater(dc as Dc, weather as WeatherModel) as Void {
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(0, 135, 176, 41);
    dc.fillRectangle(56, 134, 64, 1);
    dc.fillRectangle(66, 133, 44, 1);
    dc.fillRectangle(73, 132, 30, 1);
    dc.fillRectangle(80, 131, 16, 1);
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    var sea = weather.seaTemperature;
    if (sea == null) {
      var altitude = models.minuteModel.altitude;
      var start = 84 - (21 + dc.getTextWidthInPixels(altitude, textFont)) / 2;
      dc.drawBitmap(start, 135, bitmaps.getBitmap(Bitmaps.MOUNTAINS, Rez.Drawables.mountains));
      dc.drawText(start + 21, 131, textFont, altitude, Graphics.TEXT_JUSTIFY_LEFT);
      return;
    }
    var degreesWidth = dc.getTextWidthInPixels(sea, textFont);
    var wave = weather.waveHeight;
    var width = 46 + degreesWidth + dc.getTextWidthInPixels(wave, textFont);
    var x = 84 - width / 2;
    dc.drawBitmap(x, 136, bitmaps.getBitmap(Bitmaps.WAVES, Rez.Drawables.waves));
    dc.drawText(x + 21, 131, textFont, sea, Graphics.TEXT_JUSTIFY_LEFT);
    x += 30 + degreesWidth;
    drawBearing(dc, x + 5, 141, 5, weather.waveDirection);
    dc.drawText(x + 16, 131, textFont, wave, Graphics.TEXT_JUSTIFY_LEFT);
  }

  private function drawActiveMinutes(dc as Dc) as Void {
    var x = 42;
    var y = 159;
    var width = 92;
    var height = 8;

    var minutes = models.minuteModel.activeMinutes;

    var value = minutes.weekly;
    var split = minutes.weekly - minutes.daily;
    var max = minutes.goal;
    var fullBars = Math.floor(value / max);
    value = value % max;
    split = split - (fullBars * max);
    if (split < 0) {
      split = 0;
    }

    dc.setPenWidth(2);

    var splitAsX = Utils.scaleValue(split, max, width);
    if (split > 0) {
      dc.drawBitmap(x, y, bitmaps.getBitmap(Bitmaps.MINUTES_LINEAR_GREY, Rez.Drawables.minutesLinearGrey));
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      dc.drawRectangle(x + 1, y, splitAsX - 1, height);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
      dc.fillRectangle(x + splitAsX, y, width - splitAsX, height);
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    }
    var valueAsX = Utils.scaleValue(value, max, width);
    if (valueAsX > splitAsX) {
      dc.fillRectangle(x + splitAsX, y - 1, valueAsX - splitAsX, height + 1);
    }

    dc.drawBitmap(x, y - 1, bitmaps.getBitmap(Bitmaps.MINUTES_LINEAR_BACKGROUND, Rez.Drawables.minutesLinearBackground));

    if (fullBars == 0) {
      var weekdayAsX = 1 + Utils.scaleValue(models.dayModel.weekday, 7, width - 2);
      dc.fillPolygon([
        [x + weekdayAsX, y - 2],
        [x + weekdayAsX - 6, y - 8],
        [x + weekdayAsX + 6, y - 8]
      ]);

      if (weekdayAsX > valueAsX) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
          [x + weekdayAsX, y - 4],
          [x + weekdayAsX - 3, y - 7],
          [x + weekdayAsX + 3, y - 7]
        ]);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      }
    } else {
      for (var i = 0; i < fullBars && i <= 10; i++) {
        dc.drawBitmap(x + i * 10, y - 10, bitmaps.getBitmap(Bitmaps.STAR_TINY, Rez.Drawables.starTiny));
      }
    }
  }

  private function drawActivityCount(dc as Dc) as Void {
    var x = 42;
    var y = 158;

    var hasWorkoutToday = models.dayModel.hasWorkoutToday;

    if (hasWorkoutToday) {
      dc.drawBitmap(x - 15, y, bitmaps.getBitmap(Bitmaps.ACTIVE_LEFT, Rez.Drawables.activeLeft));
      dc.drawBitmap(x + 96, y, bitmaps.getBitmap(Bitmaps.ACTIVE_RIGHT, Rez.Drawables.activeRight));
    }
  }

  private function drawRecoveryTime(dc as Dc) as Void {
    var recoveryTime = models.minuteModel.recoveryTime;

    var x = 42;
    var y = 169;
    var width = 92;
    var height = 4;

    var max = 24;
    if (recoveryTime > 72) {
      max = 96;
    } else if (recoveryTime > 48) {
      max = 72;
    } else if (recoveryTime > 24) {
      max = 48;
    }

    var recoveryTimeAsWidth = Utils.scaleValue(recoveryTime, max, width);
    var barStartX = x + width - recoveryTimeAsWidth;

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(barStartX, y, recoveryTimeAsWidth, height);

    var segmentCount = max / 24;
    if (segmentCount > 1) {
      var segmentWidth = Utils.scaleValue(24, max, width);
      var separatorWidth = 3;
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

      for (var i = 1; i < segmentCount; i++) {
        var separatorPosFromRight = i * segmentWidth;
        var separatorX = x + width - separatorPosFromRight - 1;

        if (separatorX > barStartX) {
          dc.fillRectangle(separatorX, y, separatorWidth, height);
        }
      }
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    }
  }

  private function drawNotifications(dc as Dc) as Void {
    var current = models.secondModel;
    var connected = current.isPhoneConnected;
    var sprite = connected ? Rez.Drawables.notification : Rez.Drawables.notificationOffline;
    dc.drawBitmap(NOTIFICATIONS_X, NOTIFICATIONS_Y, bitmaps.notification.getBitmap(sprite));
    dc.setColor(connected ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    if (current.doNotDisturb) {
      dc.fillRectangle(NOTIFICATIONS_X + 11, NOTIFICATIONS_Y + 11, 9, 3);
    } else {
      var x = NOTIFICATIONS_X + (current.notificationCount >= 10 ? 5 : 10);
      dc.drawText(x, NOTIFICATIONS_Y + 5, notificationFont, current.notificationCount, Graphics.TEXT_JUSTIFY_LEFT);
    }
  }

  private function drawPulse(dc as Dc) as Void {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(PULSE_X, PULSE_Y, PULSE_WIDTH, PULSE_HEIGHT);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    var pulse = models.secondModel.heartRate;
    if (pulse instanceof String) {
      dc.fillRectangle(PULSE_X + 6, PULSE_Y + 8, 9, 3);
      dc.fillRectangle(PULSE_X + 16, PULSE_Y + 8, 9, 3);
    } else {
      var x = PULSE_X + (31 - dc.getTextWidthInPixels(pulse.toString(), numberFont)) / 2;
      dc.drawText(x, PULSE_Y + 3, numberFont, pulse, Graphics.TEXT_JUSTIFY_LEFT);
    }
  }

  private function drawSubScreen(dc as Dc) as Void {
    var subscreen = WatchUi.getSubscreen();
    var radius = subscreen.width / 2;

    var heart = getHeartBitmap();

    dc.drawBitmap(
      subscreen.x + 8,
      subscreen.y + 11,
      bitmaps.heart.getBitmap(heart)
    );

    drawPulse(dc);

    var bodyBattery = models.minuteModel.bodyBattery;
    if (bodyBattery != null && bodyBattery > 0) {
      dc.setPenWidth(6);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      if (bodyBattery == 100) {
        dc.drawCircle(subscreen.x + radius, subscreen.y + radius, radius - 3);
      } else {
        var valueAsDegrees = 90 - Utils.scaleValue(bodyBattery, 100, 360);
        dc.drawArc(
          subscreen.x + radius,
          subscreen.y + radius,
          radius - 3,
          Graphics.ARC_CLOCKWISE,
          90,
          valueAsDegrees
        );
      }
    }
  }

  private function getHeartBitmap() as ResourceId {
    var stress = self.models.minuteModel.stress;
    if (stress == null) {
      return Rez.Drawables.heart;
    }
    if (stress > 75) {
      return Rez.Drawables.heartStressHigh;
    }
    if (stress > 50) {
      return Rez.Drawables.heartStressMedium;
    }
    if (stress > 25) {
      return Rez.Drawables.heartStressLow;
    }
    return Rez.Drawables.heartRest;
  }

}
