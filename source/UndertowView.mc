import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  var models as IModelsRepository;
  var bitmaps as Bitmaps;
  var previousSecond as SecondModel?;
  private var daylight as DaylightGraph = new DaylightGraph();

  private const DATE_LEFT as Number = 34;
  private const DATE_RIGHT as Number = 102;
  private const UV_X as Number = 74;
  private const UV_Y as Number = 24;
  private const UV_WIDTH as Number = 21;
  private const UV_HEIGHT as Number = 15;
  private const UV_RADIUS as Number = 3;
  private const SECONDS_X as Number = 106;
  private const SECONDS_Y as Number = 85;
  private const SECONDS_WIDTH as Number = 19;
  private const SECONDS_HEIGHT as Number = 13;
  private const PULSE_X as Number = 128;
  private const PULSE_Y as Number = 34;
  private const PULSE_WIDTH as Number = 34;
  private const PULSE_HEIGHT as Number = 15;
  private const NOTIFICATIONS_X as Number = 133;
  private const NOTIFICATIONS_Y as Number = 77;
  private const NOTIFICATIONS_WIDTH as Number = 35;
  private const NOTIFICATIONS_HEIGHT as Number = 29;
  private const BUBBLE_WIDTH as Number = 32;
  private const STEPS_BAR_X as Number = 17;
  private const STEPS_BAR_Y as Number = 45;
  private const STEPS_BAR_WIDTH as Number = 58;
  private const WEATHER_MAX_WIDTH as Number = 160;
  private const OCEAN_SPACING as Number = 2;
  private const BEARING_SIZE as Number = 11;

  private var clockFont as FontResource = WatchUi.loadResource(Rez.Fonts.HorisontClock) as FontResource;
  private var goalFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont13) as FontResource;
  private var textFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont15) as FontResource;
  private var weatherFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont17) as FontResource;
  private var numberFont as FontResource = WatchUi.loadResource(Rez.Fonts.Horisont20) as FontResource;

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
    drawHeader(dc, weather, now);
    daylight.draw(dc, weather, now);
    drawBarometer(dc);
    drawWeatherRow(dc, weather);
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

  private function drawHeader(dc as Dc, weather as WeatherModel, now as Number) as Void {
    dc.drawText((DATE_LEFT + DATE_RIGHT) / 2, 1, numberFont, models.dayModel.date, Graphics.TEXT_JUSTIFY_CENTER);
    drawSunAndUv(dc, weather.uvIndex, now);
    drawSteps(dc);
    var time = models.secondModel.clockTime;
    dc.drawText(time.hour < 10 ? 35 : 14, 56, clockFont,
        Utils.formatTime(time.hour, time.min), Graphics.TEXT_JUSTIFY_LEFT);
    if (models.dayModel.alarm) {
      dc.drawBitmap(111, 72, bitmaps.getBitmap(Bitmaps.ALARM, Rez.Drawables.alarm));
    }
    drawSeconds(dc);
  }

  private function drawSunAndUv(dc as Dc, uv as Number?, now as Number) as Void {
    var events = models.sunTimes.next(now);
    var event = events[0];
    var sunText = Utils.formatTimeMoment(event);
    if (event != null) {
      var up = models.sunTimes.isSunrise(event);
      dc.fillRectangle(22, up ? 27 : 32, 3, 2);
      dc.fillRectangle(20, up ? 29 : 30, 7, 2);
      dc.fillRectangle(19, up ? 31 : 28, 9, 2);
    }
    dc.drawText(29, 23, weatherFont, sunText, Graphics.TEXT_JUSTIFY_LEFT);

    if (uv != null) {
      drawUv(dc, uv);
    }
  }

  private function drawUv(dc as Dc, uv as Number) as Void {
    dc.fillRoundedRectangle(UV_X, UV_Y, UV_WIDTH, UV_HEIGHT, UV_RADIUS);
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.drawText(UV_X + UV_WIDTH / 2, UV_Y - 3, textFont, uv.toString(), Graphics.TEXT_JUSTIFY_CENTER);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
  }

  private function drawSteps(dc as Dc) as Void {
    for (var dx = 0; dx < STEPS_BAR_WIDTH; dx += 4) {
      dc.fillRectangle(STEPS_BAR_X + dx, STEPS_BAR_Y + 1, 2, 2);
    }
    var steps = models.minuteModel.steps;
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var filled = completed == 1 && remainder == 0
      ? STEPS_BAR_WIDTH
      : Utils.scaleValue(remainder, steps.goal, STEPS_BAR_WIDTH);
    if (filled > STEPS_BAR_WIDTH) {
      filled = STEPS_BAR_WIDTH;
    }
    if (filled > 0) {
      dc.fillRectangle(STEPS_BAR_X, STEPS_BAR_Y, filled, 3);
    }
    if (completed == 1) {
      dc.drawBitmap(78, 42, bitmaps.getBitmap(Bitmaps.CHECK, Rez.Drawables.check));
    } else if (completed >= 2) {
      var label = completed.toString() + (completed < 10 ? "×" : "");
      dc.drawText(78, 41, goalFont, label, Graphics.TEXT_JUSTIFY_LEFT);
    }
  }

  private function drawSeconds(dc as Dc) as Void {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(SECONDS_X, SECONDS_Y, SECONDS_WIDTH, SECONDS_HEIGHT);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(SECONDS_X + 1, SECONDS_Y - 4, textFont, models.secondModel.seconds, Graphics.TEXT_JUSTIFY_LEFT);
  }

  private function drawWeatherRow(dc as Dc, weather as WeatherModel) as Void {
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    var icon = getWeatherBitmap(weather.condition);
    var air = weather.temperature;
    var wind = weather.windSpeed;
    var windDir = weather.windDirection;
    var sea = weather.seaTemperature;
    var wave = weather.waveHeight;
    var waveDir = weather.waveDirection;
    var altitude = models.minuteModel.altitude;

    var font = weatherFont;
    var textY = 129;
    var gap = 3;
    var hasIcon = icon != null;
    var totalWidth = measureWeatherRow(dc, font, gap, weather, hasIcon);
    if (totalWidth > WEATHER_MAX_WIDTH) {
      gap = 2;
      totalWidth = measureWeatherRow(dc, font, gap, weather, hasIcon);
    }
    if (totalWidth > WEATHER_MAX_WIDTH) {
      font = textFont;
      textY = 126;
      totalWidth = measureWeatherRow(dc, font, gap, weather, hasIcon);
    }
    if (totalWidth > WEATHER_MAX_WIDTH) {
      font = goalFont;
      textY = 131;
      gap = 1;
      totalWidth = measureWeatherRow(dc, font, gap, weather, hasIcon);
    }

    var x = (176 - totalWidth) / 2;
    if (icon != null) {
      dc.drawBitmap(x, 130, bitmaps.weather.getBitmap(icon));
      x += 13 + gap;
    }
    dc.drawText(x, textY, font, air, Graphics.TEXT_JUSTIFY_LEFT);
    x += dc.getTextWidthInPixels(air, font) + gap;
    if (windDir != null) {
      drawBearing(dc, x, 132, windDir);
      x += BEARING_SIZE + gap;
    }
    dc.drawText(x, textY, font, wind, Graphics.TEXT_JUSTIFY_LEFT);
    x += dc.getTextWidthInPixels(wind, font) + gap;

    if (sea == null) {
      dc.drawBitmap(x, 131, bitmaps.getBitmap(Bitmaps.MOUNTAINS, Rez.Drawables.mountains));
      x += 16 + gap;
      dc.drawText(x, textY, font, altitude, Graphics.TEXT_JUSTIFY_LEFT);
      return;
    }

    x += OCEAN_SPACING;
    dc.drawBitmap(x, 133, bitmaps.getBitmap(Bitmaps.WAVES, Rez.Drawables.waves));
    x += 13 + gap;
    dc.drawText(x, textY, font, sea, Graphics.TEXT_JUSTIFY_LEFT);
    x += dc.getTextWidthInPixels(sea, font) + gap;
    if (waveDir != null) {
      drawBearing(dc, x, 132, waveDir);
      x += BEARING_SIZE + gap;
    }
    dc.drawText(x, textY, font, wave, Graphics.TEXT_JUSTIFY_LEFT);
  }

  private function measureWeatherRow(
    dc as Dc,
    font as FontResource,
    gap as Number,
    weather as WeatherModel,
    hasIcon as Boolean
  ) as Number {
    var width = dc.getTextWidthInPixels(weather.temperature, font) + gap + dc.getTextWidthInPixels(weather.windSpeed, font);
    if (hasIcon) {
      width += 13 + gap;
    }
    if (weather.windDirection != null) {
      width += BEARING_SIZE + gap;
    }
    var sea = weather.seaTemperature;
    if (sea == null) {
      width += gap + 16 + gap + dc.getTextWidthInPixels(models.minuteModel.altitude, font);
    } else {
      width += OCEAN_SPACING + gap + 13 + gap + dc.getTextWidthInPixels(sea, font) + gap + dc.getTextWidthInPixels(weather.waveHeight, font);
      if (weather.waveDirection != null) {
        width += BEARING_SIZE + gap;
      }
    }
    return width;
  }

  private function getWeatherBitmap(condition as String?) as ResourceId? {
    if (condition == null) {
      return null;
    }
    switch (condition) {
      case "fog":
        return Rez.Drawables.weatherFog;
      case "light rain":
      case "rain":
        return Rez.Drawables.weatherRainLight;
      case "heavy rain":
        return Rez.Drawables.weatherRain;
      case "thunder":
        return Rez.Drawables.weatherThunder;
      case "snow":
      case "hail":
        return Rez.Drawables.weatherSnow;
    }
    return null;
  }

  private function drawBearing(dc as Dc, x as Number, y as Number, bearing as Numeric) as Void {
    var normalized = bearing.toFloat();
    normalized -= Math.floor(normalized / 360.0) * 360.0;
    var index = ((Math.round(normalized / 22.5).toNumber() % 16) + 16) % 16;
    dc.setClip(x, y, BEARING_SIZE, BEARING_SIZE);
    dc.drawBitmap(x - index * BEARING_SIZE, y, bitmaps.getBitmap(Bitmaps.ARROWS, Rez.Drawables.arrows));
    dc.setClip(0, 0, 176, 176);
  }

  private function drawBarometer(dc as Dc) as Void {
    var minute = models.minuteModel;
    var pressure = models.weatherModel.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    if (pressure == null) {
      return;
    }
    var x = NOTIFICATIONS_X + BUBBLE_WIDTH / 2;
    var y = 116;
    dc.drawBitmap(x - 8, y - 8, bitmaps.getBitmap(Bitmaps.BAROMETER, Rez.Drawables.barometer));
    var degrees = 3 * (pressure - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillPolygon([
      [x + Math.round(8 * dx), y + Math.round(8 * dy)],
      [x + Math.round(-4.24 * dx + 2.2 * dy), y + Math.round(-4.24 * dy - 2.2 * dx)],
      [x + Math.round(-4.24 * dx - 2.2 * dy), y + Math.round(-4.24 * dy + 2.2 * dx)]
    ]);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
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
    if (max <= 0) {
      return;
    }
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
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.drawRectangle(x + 1, y, splitAsX - 1, height);
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
      dc.fillRectangle(x + splitAsX, y, width - splitAsX, height);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }
    var valueAsX = Utils.scaleValue(value, max, width);
    if (valueAsX > splitAsX) {
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.fillRectangle(x + splitAsX, y - 1, valueAsX - splitAsX, height + 1);
    }

    dc.drawBitmap(x, y - 1, bitmaps.getBitmap(Bitmaps.MINUTES_LINEAR_BACKGROUND, Rez.Drawables.minutesLinearBackground));

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    if (fullBars == 0) {
      var weekdayAsX = 1 + Utils.scaleValue(models.dayModel.weekday, 7, width - 2);
      dc.fillPolygon([
        [x + weekdayAsX, y - 2],
        [x + weekdayAsX - 6, y - 8],
        [x + weekdayAsX + 6, y - 8]
      ]);

      if (weekdayAsX > valueAsX) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
          [x + weekdayAsX, y - 4],
          [x + weekdayAsX - 3, y - 7],
          [x + weekdayAsX + 3, y - 7]
        ]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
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

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(barStartX, y, recoveryTimeAsWidth, height);

    var segmentCount = max / 24;
    if (segmentCount > 1) {
      var segmentWidth = Utils.scaleValue(24, max, width);
      var separatorWidth = 3;
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);

      for (var i = 1; i < segmentCount; i++) {
        var separatorPosFromRight = i * segmentWidth;
        var separatorX = x + width - separatorPosFromRight - 1;

        if (separatorX > barStartX) {
          dc.fillRectangle(separatorX, y, separatorWidth, height);
        }
      }
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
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
      var label = current.notificationCount.toString();
      var x = NOTIFICATIONS_X + (BUBBLE_WIDTH - dc.getTextWidthInPixels(label, numberFont)) / 2;
      dc.drawText(x, NOTIFICATIONS_Y - 1, numberFont, label, Graphics.TEXT_JUSTIFY_LEFT);
    }
  }

  private function drawPulse(dc as Dc) as Void {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(PULSE_X, PULSE_Y, PULSE_WIDTH, PULSE_HEIGHT);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    var label = models.secondModel.heartRate.toString();
    var x = PULSE_X + (PULSE_WIDTH - dc.getTextWidthInPixels(label, numberFont)) / 2;
    dc.drawText(x, PULSE_Y - 5, numberFont, label, Graphics.TEXT_JUSTIFY_LEFT);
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
