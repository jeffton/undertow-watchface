import Toybox.Graphics;
import Toybox.Math;
import Toybox.Lang;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  var models as IModelsRepository;
  var bitmaps as Bitmaps;
  var previousSecond as SecondModel?;

  private const SECONDS_X as Number = 106;
  private const SECONDS_Y as Number = 70;
  private const SECONDS_WIDTH as Number = 21;
  private const SECONDS_HEIGHT as Number = 22;
  private const PULSE_X as Number = 129;
  private const PULSE_Y as Number = 32;
  private const PULSE_WIDTH as Number = 31;
  private const PULSE_HEIGHT as Number = 20;
  private const NOTIFICATIONS_X as Number = 147;
  private const NOTIFICATIONS_Y as Number = 94;
  private const NOTIFICATIONS_RADIUS as Number = 16;
  private const NOTIFICATIONS_PAD as Number = NOTIFICATIONS_RADIUS + 1;
  private const NOTIFICATIONS_SIZE as Number = 2 * NOTIFICATIONS_PAD + 1;

  (:debug)
  function initialize() {
    WatchFace.initialize();

    self.bitmaps = new Bitmaps();

    var useDemoRepo = true;

    if (useDemoRepo) {
      self.models = new DemoModelsRepository() as IModelsRepository;
    } else {
      self.models = new ModelsRepository() as IModelsRepository;
    }
  }

  (:release)
  function initialize() {
    WatchFace.initialize();

    self.bitmaps = new Bitmaps();
    self.models = new ModelsRepository() as IModelsRepository;
  }


  function onWeatherUpdated(data as Dictionary) {
    self.models.onWeatherUpdated(data);
    WatchUi.requestUpdate();
  }

  // Update the view
  function onUpdate(dc as Dc) as Void {
    models.updateModels();

    dc.setClip(0, 0, 176, 176);

    drawMainScreen(dc);
    drawSubScreen(dc);

    previousSecond = models.secondModel;
  }

  function onPartialUpdate(dc as Graphics.Dc) as Void {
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
      dc.setClip(NOTIFICATIONS_X - NOTIFICATIONS_PAD, NOTIFICATIONS_Y - NOTIFICATIONS_PAD,
                 NOTIFICATIONS_SIZE, NOTIFICATIONS_SIZE);
      drawNotifications(dc);
    }
  }

  function drawSeconds(dc as Dc) as Void {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.fillRectangle(SECONDS_X, SECONDS_Y, SECONDS_WIDTH, SECONDS_HEIGHT);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(
      SECONDS_X,
      SECONDS_Y - 5,
      Graphics.FONT_GLANCE_NUMBER,
      self.models.secondModel.seconds,
      Graphics.TEXT_JUSTIFY_LEFT
    );
  }

  function drawMainScreen(dc as Dc) as Void {
    // Background
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.fillRectangle(0, 0, 176, 176);

    var now = self.models.forecastTime();
    var weather = self.models.weatherModel;
    var sun = weather.sun;
    var isDaytime = sun == null || sun.height(now) >= 0;

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    drawDate(dc);
    drawTime(dc);
    drawAlarm(dc);
    drawBattery(dc);
    drawWeather(dc, isDaytime);
    drawSeaAndSun(dc, weather, now);
    DaylightGraph.draw(dc, weather, now);
    drawBarometer(dc);
    drawRecoveryTime(dc);
    drawActiveMinutes(dc);
    drawActivityCount(dc);
    drawSteps(dc);
    drawNotifications(dc);
  }

  function drawDate(dc as Dc) as Void {
    dc.drawText(
      70,
      3,
      Graphics.FONT_GLANCE,
      self.models.dayModel.date,
      Graphics.TEXT_JUSTIFY_CENTER
    );
  }

  function drawWeather(dc as Dc, isDaytime as Boolean) as Void {
    drawWeatherCondition(dc, isDaytime);

    dc.drawText(
      28,
      92,
      Graphics.FONT_GLANCE,
      self.models.weatherModel.temperature,
      Graphics.TEXT_JUSTIFY_LEFT
    );

    dc.drawText(
      84,
      92,
      Graphics.FONT_GLANCE,
      self.models.weatherModel.windSpeed,
      Graphics.TEXT_JUSTIFY_LEFT
    );

    if (self.models.weatherModel.windDirection != null) {
      drawWindBearing(dc, 73, 105, self.models.weatherModel.windDirection);
    }
  }

  function drawSeaAndSun(dc as Dc, weather as WeatherModel, now as Number) as Void {
    var solarX = 84;
    var temperature = weather.seaTemperature;
    if (temperature == null) {
      drawAltitude(dc);
    } else {
      var wideTemperature = dc.getTextWidthInPixels(temperature, Graphics.FONT_TINY) > 33;
      if (wideTemperature || dc.getTextWidthInPixels(weather.waveHeight, Graphics.FONT_TINY) > 29) {
        solarX += 3;
      }
      drawSeaTemperature(dc, temperature, wideTemperature ? 6 : 9);
    }
    drawSunTimesAndBadges(dc, weather, now, solarX);
  }

  function drawSunTimesAndBadges(dc as Dc, weather as WeatherModel, now as Number, x as Number) as Void {
    var centerY = DaylightGraph.CENTER_Y;
    var uv = weather.uvIndex;
    var precipitation = weather.precipitation;
    var showUv = uv != null && uv > 0;
    var showUmbrella = precipitation != null && precipitation >= 80;
    var events = self.models.sunTimes.next(now);
    var firstY = centerY - (showUv || showUmbrella || events[1] != null ? 23 : 12);
    var secondY = centerY - 4;

    dc.drawText(x, firstY, Graphics.FONT_TINY, Utils.formatTimeMoment(events[0]), Graphics.TEXT_JUSTIFY_CENTER);
    if (showUv) {
      var uvX = showUmbrella ? x - 8 : x;
      dc.fillRectangle(uvX - 10, secondY + 4, 20, 17);
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      dc.drawText(uvX, secondY, Graphics.FONT_TINY, uv, Graphics.TEXT_JUSTIFY_CENTER);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }
    if (showUmbrella) {
      var umbrellaX = showUv ? x + 5 : x - 5;
      dc.drawBitmap(umbrellaX, secondY + 8, bitmaps.getBitmap(Bitmaps.UMBRELLA, Rez.Drawables.umbrella));
    }
    if (!showUv && !showUmbrella && events[1] != null) {
      dc.drawText(x, secondY, Graphics.FONT_TINY, Utils.formatTimeMoment(events[1]), Graphics.TEXT_JUSTIFY_CENTER);
    }
  }

  function drawWeatherCondition(dc as Dc, isDaytime as Boolean) as Void {
    var x = 8;
    var y = 96;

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

  function getCloudOverlayBitmap(condition as String) as ResourceId? {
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

  function drawWindBearing(dc as Dc, x as Number, y as Number, angle as Numeric) as Void {
    angle = -angle - 90; // wind bearing is 0 = North and clockwise, also it's actually direction so we flip it 180 (-90 instead of +90)
    var radians = Math.toRadians(angle);
    var radius = 8;
    var cos = (radius - 3) * Math.cos(radians);
    var sin = - (radius - 3) * Math.sin(radians); // y axis is inverted
    var cos0 = radius * Math.cos(radians);
    var sin0 = - radius * Math.sin(radians); // y axis is inverted
    dc.setPenWidth(3);
    dc.drawLine(Math.round(x - cos0), Math.round(y - sin0), Math.round(x + cos), Math.round(y + sin));

    var angleArrowLeft = radians - 1.5;
    var angleArrowRight = radians + 1.5;
    var arrowRadius = 4;

    var cos1 = arrowRadius * Math.cos(angleArrowLeft);
    var cos2 = arrowRadius * Math.cos(angleArrowRight);
    var sin1 = - arrowRadius * Math.sin(angleArrowLeft);
    var sin2 = - arrowRadius * Math.sin(angleArrowRight);

    dc.fillPolygon([
        [Math.round(x + cos0), Math.round(y + sin0)], 
        [Math.round(x + cos1), Math.round(y + sin1)],
        [Math.round(x + cos2), Math.round(y + sin2)]]);
  }

  function getWeatherBitmap(condition as String) as ResourceId {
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

  function drawSteps(dc as Dc) as Void {
    var x = 29;
    var y = 30;

    var steps = self.models.minuteModel.steps;

    drawProgress(dc, x, y, steps.daily, steps.goal);
    if (steps.daily < steps.goal) {
      dc.drawBitmap(x - 8, y - 8, bitmaps.getBitmap(Bitmaps.STEPS, Rez.Drawables.steps));
    }
  }

  function drawBattery(dc as Dc) as Void {
    var x = 54;
    var y = 27;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawBitmap(x, y, bitmaps.getBitmap(Bitmaps.BATTERY, Rez.Drawables.battery));
    var height = Utils.scaleValue(self.models.minuteModel.battery, 100, 10);
    if (height > 0) {
      dc.fillRectangle(x + 2, y + 14 - height, 5, height);
    }
  }

  function drawActiveMinutes(dc as Dc) {
    var x = 42;
    var y = 160;
    var width = 92;
    var height = 8;

    var minutes = self.models.minuteModel.activeMinutes;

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
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.drawRectangle(x + 1, y, splitAsX - 1, height); // pixel adjustments compensate for 2px penwidth
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
      dc.fillRectangle(x + splitAsX, y, width - splitAsX, height);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }
    var valueAsX = Utils.scaleValue(value, max, width);
    if (valueAsX > splitAsX) {
      dc.fillRectangle(x + splitAsX, y-1, valueAsX - splitAsX, height+1);
    }
    // Note the pixels overlap with minutesLinearGrey, allowing us to draw the background on top
    dc.drawBitmap(x, y-1, bitmaps.getBitmap(Bitmaps.MINUTES_LINEAR_BACKGROUND, Rez.Drawables.minutesLinearBackground));

    if (fullBars == 0) {
      var weekdayAsX = 1 + Utils.scaleValue(models.dayModel.weekday, 7, width - 2);
      dc.fillPolygon([
        [x+weekdayAsX, y-2],
        [x+weekdayAsX - 6, y-8],
        [x+weekdayAsX + 6, y-8]
      ]);

      if (weekdayAsX > valueAsX) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
          [x + weekdayAsX, y-4],
          [x+weekdayAsX-3, y-7],
          [x+weekdayAsX+3, y-7]
        ]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      }
    } else {
      for (var i = 0; i < fullBars && i <= 10; i++) {
        dc.drawBitmap(x + i * 10, y-10, bitmaps.getBitmap(Bitmaps.STAR_TINY, Rez.Drawables.starTiny));
      }
    }
  }

  function drawActivityCount(dc as Dc) {
    var x = 42;
    var y = 159;

    var hasWorkoutToday = self.models.dayModel.hasWorkoutToday;

    if (hasWorkoutToday) {
      dc.drawBitmap(x - 15, y, bitmaps.getBitmap(Bitmaps.ACTIVE_LEFT, Rez.Drawables.activeLeft));
      dc.drawBitmap(x + 96, y, bitmaps.getBitmap(Bitmaps.ACTIVE_RIGHT, Rez.Drawables.activeRight));
    }
  }

  function drawRecoveryTime(dc as Dc) {
    var recoveryTime = self.models.minuteModel.recoveryTime;
    
    var x = 42;
    var y = 170;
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

  function drawProgress(dc as Dc, x as Number, y as Number, value as Number, max as Number) {
    var fullCircles = Math.floor(value / max);
    var radius = 7;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

    value = value % max;
    var valueAsAngle = 90 - Utils.scaleValue(value, max, 360);
    if (valueAsAngle != 90) {
      dc.setPenWidth(8);
      dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, 90, valueAsAngle);
    }
    drawProgressComplete(dc, x, y, fullCircles);
  }

  function drawProgressComplete(dc as Dc, x as Number, y as Number, fullCircles as Number) {
    if (fullCircles > 0) {
      if (fullCircles == 1) {
        dc.drawBitmap(x - 9, y - 9, bitmaps.getBitmap(Bitmaps.CHECK, Rez.Drawables.check));
      } else {
        dc.fillCircle(x, y, fullCircles >= 10 ? 12 : 9);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 12, Graphics.FONT_TINY, fullCircles, Graphics.TEXT_JUSTIFY_CENTER);
      }
    }
  }

  function drawTime(dc as Dc) as Void {
    var clockTime = self.models.secondModel.clockTime;
    var timeString = Utils.formatTime(clockTime.hour, clockTime.min);
    dc.drawText(
      102,
      40,
      Graphics.FONT_NUMBER_THAI_HOT,
      timeString,
      Graphics.TEXT_JUSTIFY_RIGHT
    );
    drawSeconds(dc);
  }

  function drawAlarm(dc as Dc) as Void {
    if (self.models.dayModel.alarm) {
      dc.drawBitmap(78, 30, bitmaps.getBitmap(Bitmaps.ALARM, Rez.Drawables.alarm));
    }
  }

  function drawSeaTemperature(dc as Dc, temperature as String, x as Number) as Void {
    dc.drawBitmap(x, 118, bitmaps.getBitmap(Bitmaps.WAVES, Rez.Drawables.waves));
    dc.drawText(x + 19, 110, Graphics.FONT_TINY, temperature, Graphics.TEXT_JUSTIFY_LEFT);
    var direction = models.weatherModel.waveDirection;
    if (direction != null) {
      drawWindBearing(dc, 21, 141, direction);
    }
    dc.drawText(32, 129, Graphics.FONT_TINY, models.weatherModel.waveHeight, Graphics.TEXT_JUSTIFY_LEFT);
  }

  function drawAltitude(dc as Dc) as Void {
    dc.drawBitmap(27, 118, bitmaps.getBitmap(Bitmaps.MOUNTAINS, Rez.Drawables.mountains));
    dc.drawText(35, 129, Graphics.FONT_TINY, models.minuteModel.altitude, Graphics.TEXT_JUSTIFY_CENTER);
  }

  function drawBarometer(dc as Dc) as Void {
    var x = 117;
    var y = 105;

    /* If close to the sea (where sea temperature is available), use absolute pressure. Altitude is often
    inaccurate so we're better off assuming it's close to zero.
    If we're far from the sea, eg in the mountains, sea level pressure is more useful on a barometer display. */
    var useSeaLevelPresure = (self.models.weatherModel.seaTemperature == null);
    var pressure = useSeaLevelPresure ? self.models.minuteModel.seaLevelPressure : 
                                        self.models.minuteModel.pressure;
    if (pressure == null) {
      return;
    }

    var r = 9.0;
    var rOpposite = 4.5;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.fillCircle(x, y, r);

    // 3 deg/hPa, 1013.25 hPa is at 0 degrees. 
    var angleDeg = (pressure - 1013.25) * -3;
    var maxAngle = 170; // keep extremes just either side of 6 o'clock to avoid wraparound
    if (angleDeg > maxAngle) {
      angleDeg = maxAngle;
    } else if (angleDeg < -maxAngle) {
      angleDeg = -maxAngle;
    }
    var angleRad = Math.toRadians(angleDeg);

    // cos and sin are swapped and negated, fixes 90 degree rotation + inverted y axis
    var needleX = x - r * Math.sin(angleRad);
    var needleY = y - r * Math.cos(angleRad);

    // Thicker end is opposite
    var endRad = angleRad + Math.PI; // 180 degrees opposite
    var p1Rad = endRad - Math.PI / 6;
    var p2Rad = endRad + Math.PI / 6;

    var p1X = x - rOpposite * Math.sin(p1Rad);
    var p1Y = y - rOpposite * Math.cos(p1Rad);
    var p2X = x - rOpposite * Math.sin(p2Rad);
    var p2Y = y - rOpposite * Math.cos(p2Rad);

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillPolygon([
        [Math.round(needleX), Math.round(needleY)],
        [Math.round(p1X), Math.round(p1Y)],
        [Math.round(p2X), Math.round(p2Y)]
    ]);
  }


  function drawNotifications(dc as Dc) as Void {
    var x = NOTIFICATIONS_X;
    var y = NOTIFICATIONS_Y;
    var radius = NOTIFICATIONS_RADIUS;
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.fillRectangle(x - NOTIFICATIONS_PAD, y - NOTIFICATIONS_PAD, NOTIFICATIONS_SIZE, NOTIFICATIONS_SIZE);

    var notifications = self.models.secondModel.notificationCount;
    if (models.secondModel.doNotDisturb) {
      notifications = "-";
    } 

    if (models.secondModel.isPhoneConnected) {
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.fillCircle(x, y, radius);
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    } else {
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.setPenWidth(2);
      dc.drawCircle(x, y, radius);
    }
    dc.drawText(
      x,
      y - 2,
      !models.secondModel.doNotDisturb && models.secondModel.notificationCount >= 10
        ? Graphics.FONT_GLANCE_NUMBER : Graphics.FONT_NUMBER_MILD,
      notifications,
      Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
    );
  }

  function drawPulse(dc as Dc) as Void {
    // small box behind transparent text so text background
    // doesn't overlap heart or ring
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.fillRectangle(PULSE_X, PULSE_Y, PULSE_WIDTH, PULSE_HEIGHT);

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(
      PULSE_X + PULSE_WIDTH / 2,
      PULSE_Y - 6,
      Graphics.FONT_GLANCE_NUMBER,
      self.models.secondModel.heartRate,
      Graphics.TEXT_JUSTIFY_CENTER
    );
  }

  function drawSubScreen(dc as Dc) {    
    var subscreen = WatchUi.getSubscreen(); // 113,0  62x62
    var radius = subscreen.width / 2;

    var heart = getHeartBitmap();

    dc.drawBitmap(
      subscreen.x + 8,
      subscreen.y + 11, 
      bitmaps.heart.getBitmap(heart)
    );

    drawPulse(dc);

    // Body battery
    var bodyBattery = self.models.minuteModel.bodyBattery;
    if (bodyBattery != null) {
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

  function getHeartBitmap() as ResourceId {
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
