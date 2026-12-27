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
  private const CLOCK_TOP as Number = 133;
  private const DIGIT_WIDTH as Number = 44;
  private const DIGIT_STEP as Number = 39;
  private var models as IModelsRepository;
  private var icons as Icons = new Icons();
  private var graph as ForecastPlot = new ForecastPlot();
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
    dc.setAntiAlias(true);
    if (dim) {
      drawFace(dc, event, true);
    } else {
      drawActiveFace(dc, event, deferGraph);
      drawBattery(dc);
    }
    graph.draw(dc, models.weatherModel, now, dim, deferGraph);
    drawLiveFields(dc, dim);

    if (dim) {
      var phase = models.secondModel.clockTime.min % 2;
      for (var y = 0; y < dc.getHeight(); y += mask.getHeight()) {
        dc.drawBitmap(-phase, y, mask);
      }
    }
  }

  private function drawActiveFace(dc as Dc, event as Time.Moment?, waking as Boolean) as Void {
    if (activeMinute != models.minuteModel || activeSun != event || activeWeather != models.weatherModel) {
      if (waking) {
        drawFace(dc, event, false);
        return;
      }
      drawFace(activeFace.getDc(), event, false);
      activeMinute = models.minuteModel;
      activeSun = event;
      activeWeather = models.weatherModel;
    }
    dc.drawBitmap(0, 0, activeFace);
  }

  private function drawFace(dc as Dc, event as Time.Moment?, dim as Boolean) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.WHITE, Graphics.COLOR_BLACK);
    dc.clear();
    Training.drawRing(dc, models, icons, smallFont, dim);
    drawBodyZone(dc, dim);
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(195, 117, largeFont, models.dayModel.date, MIDDLE);
    drawClock(dc, dim);
    drawWeatherRow(dc, models.weatherModel);
    drawWeatherInstruments(dc, models.weatherModel, event, dim);
  }

  private function drawBodyZone(dc as Dc, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var heart = icons.stressBitmap(minute.stress);
    dc.drawBitmap(BODY_CENTER_X - heart.getWidth() / 2, 32, heart);
    drawSteps(dc, STEP_BAR_X, minute.steps, dim);
    drawBodyBattery(dc, 2 * BODY_CENTER_X - STEP_BAR_X - BODY_BAR_WIDTH, minute.bodyBattery, dim);
    if (minute.recoveryTime > 0) {
      Training.drawRecoveryDial(dc, 269, 52, minute.recoveryTime, icons, dim);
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
    dc.drawBitmap(boxX + (BODY_BAR_WIDTH - shoe.getWidth()) / 2, 95, shoe);
    if (steps.goal <= 0) {
      return;
    }
    var completed = steps.daily / steps.goal;
    var remainder = steps.daily % steps.goal;
    var ratio = completed > 0 && remainder == 0 ? 1.0 : remainder.toFloat() / steps.goal.toFloat();

    var boxY = dim ? 74 : 72;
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
      dc.drawLine(badgeX - 6, 56, badgeX - 2, 60);
      dc.drawLine(badgeX - 2, 60, badgeX + 6, 52);
    } else if (completed > 1) {
      dc.drawText(badgeX, 56, smallFont, completed.toString() + "×", MIDDLE);
    }
  }

  private function drawBodyBattery(dc as Dc, boxX as Number, energy as Number?, dim as Boolean) as Void {
    var color = Tide.energyColor(energy);
    var hi = Tide.energyHighlight(energy);
    var boxY = dim ? 74 : 72;
    var boxW = BODY_BAR_WIDTH;
    var boxH = dim ? 16 : 20;
    var nubY = boxY + (boxH - 8) / 2;
    var bolt = icons.boltBitmap(energy);
    dc.drawBitmap(boxX + (boxW - bolt.getWidth()) / 2, 94, bolt);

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

  private function drawBattery(dc as Dc) as Void {
    var battery = Math.round(System.getSystemStats().battery).toNumber();
    var fillColor = battery <= 15 ? Tide.CRIMSON : battery <= 25 ? Tide.AMBER : Tide.SEA;
    var hiColor = battery <= 15 ? 0xFF8898 : battery <= 25 ? 0xFFCC78 : Tide.SEA_HI;
    Tide.ink(dc, Tide.PEARL, 1);
    dc.fillRectangle(43, 173, 6, 3);
    Tide.ink(dc, Tide.WHITE, 1);
    dc.fillRectangle(44, 173, 4, 1);
    Tide.ink(dc, Tide.PEARL, 1);
    dc.fillRectangle(40, 176, 12, 21);
    Tide.ink(dc, 0x11151B, 1);
    dc.fillRectangle(41, 177, 10, 19);
    var charge = Utils.scaleValue(battery, 100, 17);
    if (charge > 17) {
      charge = 17;
    }
    if (charge > 0) {
      var top = 195 - charge;
      Tide.ink(dc, fillColor, 1);
      dc.fillRectangle(42, top, 8, charge);
      Tide.ink(dc, hiColor, 1);
      dc.fillRectangle(42, top, 2, charge);
    }
  }

  private function drawClock(dc as Dc, dim as Boolean) as Void {
    var time = models.secondModel.clockTime;
    var twoDigitHour = time.hour >= 10;
    var colonX = clockColonX(time.hour);
    var minStart = colonX + 6;
    if (twoDigitHour) {
      dc.drawBitmap(colonX - 6 - DIGIT_STEP - DIGIT_WIDTH, CLOCK_TOP, icons.hourDigit(time.hour / 10, dim));
    }
    dc.drawBitmap(colonX - 6 - DIGIT_WIDTH, CLOCK_TOP, icons.hourDigit(time.hour % 10, dim));
    dc.drawBitmap(minStart, CLOCK_TOP, icons.minDigit(time.min / 10, dim));
    dc.drawBitmap(minStart + DIGIT_STEP, CLOCK_TOP, icons.minDigit(time.min % 10, dim));
    drawCelColon(dc, colonX, CLOCK_TOP + 34, dim);
  }

  private function clockColonX(hour as Number) as Number {
    return hour >= 10 ? 164 : 146;
  }

  private function drawLiveFields(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(BODY_CENTER_X, 83, largeFont, second.heartRate.toString(), MIDDLE);
    drawNotifications(dc, dim);
    var secLeft = clockColonX(second.clockTime.hour) + 6 + DIGIT_STEP + DIGIT_WIDTH + 3;
    var secText = second.seconds;
    if (second.alarm) {
      var secCenter = secLeft + dc.getTextWidthInPixels(secText, medFont) / 2;
      dc.drawBitmap(secCenter - 10, CLOCK_TOP + 21, icons.alarm.get(Rez.Drawables.Alarm));
    }
    if (!dim) {
      Tide.ink(dc, Tide.DROP, 1);
      dc.drawText(secLeft + 2, CLOCK_TOP + 56, medFont, secText, LEFT);
      Tide.ink(dc, Tide.PAPER, 1);
      dc.drawText(secLeft, CLOCK_TOP + 54, medFont, secText, LEFT);
    }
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

  private function drawNotifications(dc as Dc, dim as Boolean) as Void {
    var second = models.secondModel;
    if (!second.isPhoneConnected) {
      dc.drawBitmap(315, 118, icons.phoneOfflineBitmap(dim));
    }
    if (second.doNotDisturb) {
      dc.drawBitmap(298, 146, icons.notifBitmap(true, dim));
    } else if (second.notificationCount > 0) {
      dc.drawBitmap(298, 146, icons.notifBitmap(false, dim));
      Tide.ink(dc, dim ? Tide.PAPER : Tide.INK, 1);
      dc.drawText(327, 164, medFont, second.notificationCount.toString(), MIDDLE);
    }
  }

  private function drawWeatherRow(dc as Dc, weather as WeatherModel) as Void {
    var sea = weather.seaTemperature;
    var water = sea == null ? models.minuteModel.altitude : sea;
    var text = weather.temperature + weather.windSpeed + water + (sea == null ? "" : weather.waveHeight);
    var weatherIcon = icons.weatherBitmap(weather.condition);
    var icon = weatherIcon != null;
    var iconsCount = (icon ? 2 : 1) + (weather.windDirection == null ? 0 : 1) + (sea != null && weather.waveDirection != null ? 1 : 0);
    var gaps = (sea == null ? 20 : 26) + iconsCount * 24;
    var font = medFont;
    var textWidth = dc.getTextWidthInPixels(text, font);
    if (textWidth + gaps > 292) {
      font = smallFont;
      textWidth = dc.getTextWidthInPixels(text, font);
    }
    var x = (390 - textWidth - gaps) / 2;
    var y = 294;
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
    var seaIcon = icons.sea.get(sea == null ? Rez.Drawables.Mountains : Rez.Drawables.SeaWave);
    dc.drawBitmap(x - 3, y - 12, seaIcon);
    x += 28;
    Tide.ink(dc, sea == null ? Tide.SILVER : Tide.SEA_HI, 1);
    dc.drawText(x, y, font, water, LEFT);
    if (sea != null) {
      x += dc.getTextWidthInPixels(water, font) + 4;
      var wave = weather.waveDirection;
      if (wave != null) {
        Tide.bearing(dc, x + 9, y, wave, Tide.SEA);
        x += 23;
      }
      Tide.ink(dc, Tide.SEA_HI, 1);
      dc.drawText(x, y, font, weather.waveHeight, LEFT);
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
      totalW += 12;
    }
    if (hasSun && hasUv) {
      totalW += 10;
    }
    if (totalW == 0) {
      return;
    }

    var x = 195 - totalW / 2;
    var cy = 330;

    if (hasBaro) {
      if (!dim) {
        dc.drawBitmap(x, cy - 19, icons.barometer.get(Rez.Drawables.BarometerDial));
        Tide.pressureNeedle(dc, x + 18, cy - 1, pressure as Float);
      } else {
        Tide.pressureOutline(dc, x + 18, cy - 1, pressure as Float);
      }
      x += baroW + 12;
    }

    if (hasSun) {
      var sunIcon = icons.sun.get(sunRise ? Rez.Drawables.SunRise : Rez.Drawables.SunSet);
      dc.drawBitmap(x, cy - 10, sunIcon);
      Tide.ink(dc, Tide.SUN, 1);
      dc.drawText(x + 29, cy, medFont, sunTime, LEFT);
      x += sunW + 10;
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
