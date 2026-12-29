import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class UndertowView extends WatchUi.WatchFace {
  private const MIDDLE as Number = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
  private const LEFT as Number = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
  private const BODY_CENTER_X as Number = 195;
  private const BODY_BAR_WIDTH as Number = 65;
  private const STEP_BAR_X as Number = 84;
  private const CLOCK_TOP as Number = 137;
  private const COLON_X as Number = 194;
  private const DIGIT_WIDTH as Number = 44;
  private const DIGIT_STEP as Number = 39;
  private var models as IModelsRepository;
  private var icons as Icons = new Icons();
  private var graph as ForecastPlot?;
  private var light as LightDial?;
  private var largeFont as FontResource = WatchUi.loadResource(Rez.Fonts.ComicLarge) as FontResource;
  private var medFont as FontResource = WatchUi.loadResource(Rez.Fonts.ComicMed) as FontResource;
  private var smallFont as FontResource = WatchUi.loadResource(Rez.Fonts.ComicSmall) as FontResource;
  private var mask as BitmapResource = WatchUi.loadResource(Rez.Drawables.SleepMask) as BitmapResource;
  private var sleeping as Boolean = false;
  private var justWoke as Boolean = false;
  private var activeFace as BufferedBitmap = Graphics.createBufferedBitmap({:width => 390, :height => 390}).get() as BufferedBitmap;
  private var activeMinute as MinuteModel?;
  private var activeSun as Time.Moment?;
  private var activeWeather as WeatherModel?;
  private var activeDaytime as Boolean = false;

  (:debug)
  function initialize() {
    WatchFace.initialize();
    models = new DemoModelsRepository() as IModelsRepository;
    selectLook();
  }

  (:release)
  function initialize() {
    WatchFace.initialize();
    models = new ModelsRepository() as IModelsRepository;
    selectLook();
  }

  function selectLook() as Void {
    activeMinute = null;
    if (Properties.getValue("look") == 1) {
      graph = null;
      light = new LightDial();
    } else {
      light = null;
      graph = new ForecastPlot();
    }
  }

  function onWeatherUpdated(data as Dictionary) as Void {
    models.onWeatherUpdated(data);
    WatchUi.requestUpdate();
  }

  function onStorageChanged() as Void {
    models.onStorageChanged();
    WatchUi.requestUpdate();
  }

  function onEnterSleep() as Void {
    sleeping = true;
    justWoke = false;
  }

  function onExitSleep() as Void {
    sleeping = false;
    justWoke = true;
    WatchUi.requestUpdate();
  }

  function onUpdate(dc as Dc) as Void {
    var now = models.updateModels();
    var mode = System.getDisplayMode();
    if (mode == System.DISPLAY_MODE_OFF) {
      return;
    }
    var dim = sleeping || mode == System.DISPLAY_MODE_LOW_POWER;
    var deferGraph = justWoke && !dim;
    if (!dim) {
      justWoke = false;
    }
    var event = models.sunTimes.next(now);
    var daytime = models.sunTimes.isDaytime(now);
    dc.setAntiAlias(true);
    if (dim) {
      drawFace(dc, event, true, daytime);
    } else {
      drawActiveFace(dc, event, deferGraph, daytime);
    }
    if (light != null) {
      drawNotifications(dc, dim, 257, 75, 100, 82);
      if (!dim) {
        drawSeconds(dc, light.secondsX(models.secondModel), 195);
      }
    } else {
      drawBattery(dc, dim);
      graph.draw(dc, models.weatherModel, now, dim, deferGraph);
      drawLiveFields(dc, dim);
    }

    if (dim) {
      var phase = models.secondModel.clockTime.min % 2;
      for (var y = 0; y < dc.getHeight(); y += mask.getHeight()) {
        dc.drawBitmap(-phase, y, mask);
      }
    }
  }

  private function drawActiveFace(dc as Dc, event as Time.Moment?, waking as Boolean, daytime as Boolean) as Void {
    if (activeMinute != models.minuteModel || activeSun != event || activeWeather != models.weatherModel || activeDaytime != daytime) {
      if (waking) {
        drawFace(dc, event, false, daytime);
        return;
      }
      drawFace(activeFace.getDc(), event, false, daytime);
      activeMinute = models.minuteModel;
      activeSun = event;
      activeWeather = models.weatherModel;
      activeDaytime = daytime;
    }
    dc.drawBitmap(0, 0, activeFace);
  }

  private function drawFace(dc as Dc, event as Time.Moment?, dim as Boolean, daytime as Boolean) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.WHITE, Graphics.COLOR_BLACK);
    dc.clear();
    if (light != null) {
      light.draw(dc, models, icons, event, dim);
      drawWeatherRow(dc, models.weatherModel, daytime, 243);
      return;
    }
    Training.drawRing(dc, models, icons, smallFont, dim);
    drawBodyZone(dc, dim);
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(195, 121, largeFont, models.dayModel.date, MIDDLE);
    drawClock(dc, dim);
    drawWeatherRow(dc, models.weatherModel, daytime, 294);
    drawWeatherInstruments(dc, models.weatherModel, event, dim);
  }

  private function drawBodyZone(dc as Dc, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var heart = icons.stressBitmap(minute.stress);
    dc.drawBitmap(BODY_CENTER_X - heart.getWidth() / 2, 38, heart);
    drawSteps(dc, STEP_BAR_X, minute.steps, dim);
    drawBodyBattery(dc, 2 * BODY_CENTER_X - STEP_BAR_X - BODY_BAR_WIDTH, minute.bodyBattery, dim);
    if (minute.recoveryTime > 0) {
      Training.drawRecoveryDial(dc, 269, 58, minute.recoveryTime, icons, dim);
    }
  }

  private function drawBarFrame(
    dc as Dc,
    boxX as Number,
    boxY as Number,
    boxW as Number,
    boxH as Number,
    dim as Boolean
  ) as Void {
    if (dim) {
      Tide.ink(dc, Tide.PEARL, 1);
      dc.drawRectangle(boxX, boxY, boxW, boxH);
      return;
    }
    Tide.ink(dc, Tide.DROP, 1);
    dc.fillRectangle(boxX + 2, boxY + 2, boxW, boxH);
    Tide.ink(dc, Tide.PEARL, 1);
    dc.fillRectangle(boxX, boxY, boxW, boxH);
    Tide.ink(dc, Tide.WHITE, 1);
    dc.fillRectangle(boxX + 1, boxY, boxW - 2, 1);
    Tide.ink(dc, Tide.SILVER, 1);
    dc.fillRectangle(boxX + 1, boxY + boxH - 1, boxW - 2, 1);
    Tide.ink(dc, 0x0B0F14, 1);
    dc.fillRectangle(boxX + 2, boxY + 2, boxW - 4, boxH - 4);
  }

  private function skewPoly(
    x as Numeric,
    y as Numeric,
    w as Numeric,
    h as Numeric,
    skew as Numeric
  ) as Array<[Numeric, Numeric]> {
    return [
      [x + skew, y],
      [x + skew + w, y],
      [x + w, y + h],
      [x, y + h]
    ] as Array<[Numeric, Numeric]>;
  }

  private function drawSteps(dc as Dc, boxX as Number, steps as DailyWeekly, dim as Boolean) as Void {
    var shoe = icons.shoe.get(Rez.Drawables.StepsShoe);
    dc.drawBitmap(boxX + (BODY_BAR_WIDTH - shoe.getWidth()) / 2, 101, shoe);
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var ratio = completed > 0 && remainder == 0 ? 1.0 : remainder.toFloat() / steps.goal.toFloat();

    var boxY = dim ? 80 : 78;
    var boxW = BODY_BAR_WIDTH;
    var boxH = dim ? 16 : 20;
    var skew = dim ? 3.0 : 4.0;
    var frameW = boxW.toFloat() - skew;

    if (dim) {
      Tide.ink(dc, Tide.PEARL, 1);
      Tide.strokePolygon(dc, skewPoly(boxX, boxY, frameW - 1, boxH - 1, skew));
    } else {
      Tide.ink(dc, Tide.DROP, 1);
      dc.fillPolygon(skewPoly(boxX + 2, boxY + 2, frameW, boxH, skew));
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillPolygon(skewPoly(boxX, boxY, frameW, boxH, skew));
      Tide.ink(dc, Tide.WHITE, 1);
      dc.drawLine(boxX + skew.toNumber() + 1, boxY, boxX + boxW - 1, boxY);
      Tide.ink(dc, Tide.SILVER, 1);
      dc.drawLine(boxX + 1, boxY + boxH - 1, boxX + frameW.toNumber() - 1, boxY + boxH - 1);
      var cavitySkew = (boxH - 4).toFloat() * skew / boxH.toFloat();
      var cavityX = boxX.toFloat() + 2.0 + skew * 2.0 / boxH.toFloat();
      Tide.ink(dc, 0x0B0F14, 1);
      dc.fillPolygon(skewPoly(cavityX, boxY + 2, frameW - 4.0, boxH - 4, cavitySkew));
    }

    var padY = dim ? 3 : 4;
    var cellY = boxY + padY;
    var cellH = boxH - 2 * padY;
    var cellSkew = cellH.toFloat() * skew / boxH.toFloat();
    var hiSkew = 3.0 * skew / boxH.toFloat();
    var segW = 9.0;
    var gap = 2.0;
    var contentW = 5.0 * segW + 4.0 * gap;
    var padX = (frameW - contentW) / 2.0;
    var innerX = boxX.toFloat() + padX + skew * padY.toFloat() / boxH.toFloat();
    var progressCells = ratio * 5.0;

    for (var i = 0; i < 5; i++) {
      var sx = innerX + i.toFloat() * (segW + gap);
      if (!dim) {
        Tide.ink(dc, Tide.TRACK, 1);
        dc.fillPolygon(skewPoly(sx, cellY, segW, cellH, cellSkew));
      }

      var cellFill = progressCells - i.toFloat();
      if (cellFill > 1.0) {
        cellFill = 1.0;
      }
      if (cellFill > 0.0) {
        var fill = cellFill * segW;
        var minFill = dim ? 1.0 : 2.0;
        if (fill < minFill) {
          fill = minFill;
        }
        Tide.ink(dc, Tide.CORAL, 1);
        dc.fillPolygon(skewPoly(sx, cellY, fill, cellH, cellSkew));
        if (!dim) {
          Tide.ink(dc, Tide.CORAL_HI, 1);
          dc.fillPolygon(skewPoly(sx + cellSkew - hiSkew, cellY, fill, 3, hiSkew));
        }
      }
    }

    var badgeX = boxX + boxW / 2;
    Tide.ink(dc, Tide.CORAL_HI, 2);
    if (completed == 1) {
      dc.drawLine(badgeX - 6, 62, badgeX - 2, 66);
      dc.drawLine(badgeX - 2, 66, badgeX + 6, 58);
    } else if (completed > 1) {
      dc.drawText(badgeX, 62, smallFont, completed.toString() + "×", MIDDLE);
    }
  }

  private function drawBodyBattery(dc as Dc, boxX as Number, energy as Number?, dim as Boolean) as Void {
    var color = Tide.energyColor(energy);
    var hi = Tide.energyHighlight(energy);
    var boxY = dim ? 80 : 78;
    var boxW = BODY_BAR_WIDTH;
    var boxH = dim ? 16 : 20;
    var nubY = boxY + (boxH - 8) / 2;
    var bolt = icons.boltBitmap(energy);
    dc.drawBitmap(boxX + (boxW - bolt.getWidth()) / 2, 100, bolt);

    drawBarFrame(dc, boxX, boxY, boxW, boxH, dim);
    if (dim) {
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(boxX + boxW, nubY, 4, 8);
    } else {
      Tide.ink(dc, Tide.DROP, 1);
      dc.fillRectangle(boxX + boxW + 1, nubY + 2, 4, 8);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(boxX + boxW, nubY, 4, 8);
      Tide.ink(dc, Tide.WHITE, 1);
      dc.fillRectangle(boxX + boxW, nubY, 4, 2);
      Tide.ink(dc, Tide.SILVER, 1);
      dc.fillRectangle(boxX + boxW, nubY + 6, 4, 2);
    }

    var innerX = boxX + 4;
    var gap = 3;
    var segW = (boxW - 8 - 3 * gap) / 4;
    var cellY = dim ? boxY + 3 : boxY + 4;
    var cellH = dim ? boxH - 6 : boxH - 8;

    for (var i = 0; i < 4; i++) {
      var sx = innerX + i * (segW + gap);
      if (!dim) {
        Tide.ink(dc, Tide.TRACK, 1);
        dc.fillRectangle(sx, cellY, segW, cellH);
      }
      if (energy != null && energy > i * 25) {
        var part = energy - i * 25;
        if (part > 25) {
          part = 25;
        }
        var fill = Utils.scaleValue(part, 25, segW);
        if (fill > 0) {
          Tide.ink(dc, color, 1);
          dc.fillRectangle(sx, cellY, fill, cellH);
          if (!dim) {
            Tide.ink(dc, hi, 1);
            dc.fillRectangle(sx, cellY, fill, 3);
          }
        }
      }
    }
  }

  private function drawBattery(dc as Dc, dim as Boolean) as Void {
    var battery = models.secondModel.battery;
    var fillColor = battery <= 15 ? Tide.CRIMSON : battery <= 25 ? Tide.AMBER : Tide.SEA;
    var charge = Utils.scaleValue(battery, 100, 17);
    if (charge < 0) {
      charge = 0;
    } else if (charge > 17) {
      charge = 17;
    }
    if (dim) {
      if (battery > 0 && charge == 0) {
        charge = 1;
      }
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(43, 177, 6, 3);
      dc.drawRectangle(40, 180, 12, 21);
      if (charge > 0) {
        Tide.ink(dc, fillColor, 1);
        dc.fillRectangle(42, 199 - charge, 8, charge);
      }
      return;
    }
    var hiColor = battery <= 15 ? 0xFF8898 : battery <= 25 ? 0xFFCC78 : Tide.SEA_HI;
    Tide.ink(dc, Tide.PEARL, 1);
    dc.fillRectangle(43, 177, 6, 3);
    Tide.ink(dc, Tide.WHITE, 1);
    dc.fillRectangle(44, 177, 4, 1);
    Tide.ink(dc, Tide.PEARL, 1);
    dc.fillRectangle(40, 180, 12, 21);
    Tide.ink(dc, 0x11151B, 1);
    dc.fillRectangle(41, 181, 10, 19);
    if (charge > 0) {
      var top = 199 - charge;
      Tide.ink(dc, fillColor, 1);
      dc.fillRectangle(42, top, 8, charge);
      Tide.ink(dc, hiColor, 1);
      dc.fillRectangle(42, top, 2, charge);
    }
  }

  private function drawClock(dc as Dc, dim as Boolean) as Void {
    var time = models.secondModel.clockTime;
    var twoDigitHour = time.hour >= 10;
    var minStart = COLON_X + 6;
    if (twoDigitHour) {
      dc.drawBitmap(COLON_X - 6 - DIGIT_STEP - DIGIT_WIDTH, CLOCK_TOP, icons.hourDigit(time.hour / 10, dim));
    }
    dc.drawBitmap(COLON_X - 6 - DIGIT_WIDTH, CLOCK_TOP, icons.hourDigit(time.hour % 10, dim));
    dc.drawBitmap(minStart, CLOCK_TOP, icons.minDigit(time.min / 10, dim));
    dc.drawBitmap(minStart + DIGIT_STEP, CLOCK_TOP, icons.minDigit(time.min % 10, dim));
    drawCelColon(dc, COLON_X, CLOCK_TOP + 34, dim);
  }

  private function drawLiveFields(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(BODY_CENTER_X, 89, largeFont, second.heartRate.toString(), MIDDLE);
    drawNotifications(dc, dim, 300, CLOCK_TOP, 324, 186);
    if (second.alarm) {
      dc.drawBitmap(36, 152, icons.alarm.get(Rez.Drawables.Alarm));
    }
    if (!dim) {
      drawSeconds(dc, COLON_X + 6 + DIGIT_STEP + DIGIT_WIDTH + 2, CLOCK_TOP + 54);
    }
  }

  private function drawSeconds(dc as Dc, x as Number, y as Number) as Void {
    var secText = models.secondModel.seconds;
    Tide.ink(dc, Tide.DROP, 1);
    dc.drawText(x + 2, y + 2, medFont, secText, LEFT);
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(x, y, medFont, secText, LEFT);
  }

  private function drawCelColon(dc as Dc, x as Number, y as Number, dim as Boolean) as Void {
    for (var i = -1; i <= 1; i += 2) {
      var dy = y + i * 14;
      Tide.ink(dc, dim ? 0x525C68 : Tide.DROP, 1);
      dc.fillRectangle(x - 2, dy - 2, 9, 9);
      Tide.ink(dc, dim ? Graphics.COLOR_BLACK : Tide.INK, 1);
      dc.fillRectangle(x - 4, dy - 4, 9, 9);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(x - 3, dy - 3, 7, 7);
      Tide.ink(dc, Tide.WHITE, 1);
      dc.fillRectangle(x - 3, dy - 3, 7, 2);
    }
  }

  private function drawNotifications(dc as Dc, dim as Boolean, x as Number, y as Number, phoneX as Number, phoneY as Number) as Void {
    var second = models.secondModel;
    if (!second.isPhoneConnected) {
      dc.drawBitmap(phoneX, phoneY, icons.phoneOfflineBitmap(dim));
    }
    var dnd = second.doNotDisturb;
    if (dnd || second.notificationCount > 0) {
      var bubbleTop = dim || dnd ? y + 2 : y;
      dc.drawBitmap(x, bubbleTop, icons.notifBitmap(dnd, dim));
      if (!dnd) {
        Tide.ink(dc, dim ? Tide.PAPER : Tide.INK, 1);
        dc.drawText(x + 29, bubbleTop + 18, medFont, second.notificationCount.toString(), MIDDLE);
      }
    }
  }

  private function drawWeatherRow(dc as Dc, weather as WeatherModel, daytime as Boolean, y as Number) as Void {
    var sea = weather.seaTemperature;
    var height = weather.waveHeight;
    var marine = sea != null || height != null;
    var water = sea != null ? sea : marine ? "" : models.minuteModel.altitude;
    var text = weather.temperature + weather.windSpeed + water + (height == null ? "" : height);
    var weatherIcon = icons.weatherBitmap(weather.condition, daytime);
    var icon = weatherIcon != null;
    var iconsCount = (icon ? 2 : 1) + (weather.windDirection == null ? 0 : 1) + (height != null && weather.waveDirection != null ? 1 : 0);
    var gaps = (sea != null && height != null ? 26 : 20) + iconsCount * 24;
    var font = light != null && marine ? largeFont : medFont;
    var textWidth = dc.getTextWidthInPixels(text, font);
    if (textWidth + gaps > (light != null ? 326 : 292)) {
      font = light != null ? medFont : smallFont;
      textWidth = dc.getTextWidthInPixels(text, font);
    }
    var x = (390 - textWidth - gaps) / 2;
    if (weatherIcon != null) {
      dc.drawBitmap(x - 3, y - 12, weatherIcon);
      x += 26;
    }
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(x, y, font, weather.temperature, LEFT);
    x += dc.getTextWidthInPixels(weather.temperature, font) + 4;
    var windSpeedValue = weather.windSpeedValue;
    var windColor = windSpeedValue != null ? Tide.windColor(windSpeedValue, true) : null;
    var wind = weather.windDirection;
    if (wind != null) {
      Tide.bearing(dc, x + 9, y, wind, windColor != null ? windColor : Tide.PEARL);
      x += 23;
    }
    Tide.ink(dc, windColor != null ? windColor : Tide.SILVER, 1);
    dc.drawText(x, y, font, weather.windSpeed, LEFT);
    x += dc.getTextWidthInPixels(weather.windSpeed, font) + 12;
    var seaIcon = icons.sea.get(marine ? Rez.Drawables.SeaWave : Rez.Drawables.Mountains);
    dc.drawBitmap(x - 3, y - 12, seaIcon);
    x += 28;
    if (water != "") {
      Tide.ink(dc, marine ? Tide.SEA_HI : Tide.SILVER, 1);
      dc.drawText(x, y, font, water, LEFT);
      x += dc.getTextWidthInPixels(water, font) + 4;
    }
    if (height != null) {
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.bearing(dc, x + 9, y, wave, Tide.SEA);
        x += 23;
      }
      Tide.ink(dc, Tide.SEA_HI, 1);
      dc.drawText(x, y, font, height, LEFT);
    }
  }

  private function drawWeatherInstruments(dc as Dc, weather as WeatherModel, event as Time.Moment?, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var pressure = weather.seaTemperature == null ? minute.seaLevelPressure : minute.pressure;
    var uv = weather.uvIndex;

    var hasBaro = pressure != null;
    var hasSun = event != null;
    var hasUv = uv != null && uv > 0;
    var sunTime = hasSun ? Utils.formatTimeMoment(event) : "";
    var sunRise = hasSun && models.sunTimes.isSunrise(event) == true;
    var sunW = hasSun ? 24 + 5 + dc.getTextWidthInPixels(sunTime, medFont) : 0;
    var baroW = hasBaro ? 38 : 0;
    var uvW = hasUv ? ((uv as Number) >= 10 ? 38 : 34) : 0;

    var totalW = baroW + sunW + uvW;
    if (hasBaro && (hasSun || hasUv)) {
      totalW += 9;
    }
    if (hasSun && hasUv) {
      totalW += 8;
    }
    if (totalW == 0) {
      return;
    }

    var x = 195 - totalW / 2;
    var cy = 328;

    if (hasBaro) {
      if (!dim) {
        dc.drawBitmap(x, cy - 19, icons.barometer.get(Rez.Drawables.BarometerDial));
        Tide.pressureNeedle(dc, x + 18, cy - 1, pressure as Float);
      } else {
        Tide.pressureOutline(dc, x + 18, cy - 1, pressure as Float);
      }
      x += baroW + 9;
    }

    if (hasSun) {
      var sunIcon = icons.sun.get(sunRise ? Rez.Drawables.SunRise : Rez.Drawables.SunSet);
      dc.drawBitmap(x, cy - 10, sunIcon);
      Tide.ink(dc, Tide.SUN, 1);
      dc.drawText(x + 29, cy, medFont, sunTime, LEFT);
      x += sunW + 8;
    }

    if (hasUv) {
      var uvVal = uv as Number;
      var uvH = 26;
      var uvY = cy - uvH / 2;
      var badge = Tide.chamferPoints(x, uvY, uvW, uvH, 3);
      if (dim) {
        Tide.ink(dc, Tide.uvDimColor(uvVal), 2);
        Tide.strokePolygon(dc, badge);
      } else {
        Tide.ink(dc, Tide.DROP, 1);
        dc.fillPolygon(Tide.chamferPoints(x + 2, uvY + 2, uvW, uvH, 3));
        Tide.ink(dc, Tide.uvColor(uvVal), 1);
        dc.fillPolygon(badge);
        Tide.ink(dc, Tide.uvHighlight(uvVal), 1);
        dc.fillRectangle(x + 3, uvY + 1, uvW - 6, 3);
        Tide.ink(dc, Tide.INK, 2);
        Tide.strokePolygon(dc, badge);
        Tide.ink(dc, Tide.uvTextColor(uvVal), 1);
      }
      dc.drawText(x + uvW / 2, cy, medFont, uvVal.toString(), MIDDLE);
    }
  }
}
