import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Time;
import Toybox.Time.Gregorian;

class ForecastPlot {
  private const HORIZON as Number = 49;
  private static const LEFT as Number = 4;
  private static const HOUR as Number = 12;
  private static const SPAN as Number = 24 * HOUR;
  private static const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private const STEP as Number = HOUR / 2;
  private const HALF_HOUR as Number = HOUR_SECONDS / 2;
  static const WIND_ARROW_COUNT as Number = 8;
  private static const WIND_ARROW_STEP as Number = SPAN / WIND_ARROW_COUNT;
  private static const WIND_ARROW_START as Number = WIND_ARROW_STEP / 2;
  private const WIND_ARROW_Y as Number = HORIZON + 15;
  private var activeImage as BufferedBitmap;
  private var aodImage as BufferedBitmap;
  private var activeForecast as WeatherModel?;
  private var activeSlot as Number?;
  private var aodForecast as WeatherModel?;
  private var aodSlot as Number?;
  private var tickBaseHour as Number?;
  private var tickSun as SunModel?;
  private var tickHours as Array<Number> = new Array<Number>[25];

  function initialize() {
    activeImage = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 72}).get() as BufferedBitmap;
    aodImage = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 72}).get() as BufferedBitmap;
  }

  function draw(
    dc as Dc,
    weather as WeatherModel,
    now as Number,
    dim as Boolean,
    deferRender as Boolean
  ) as Void {
    if (weather.sun == null && weather.cloudForecast == null) {
      return;
    }
    var slot = slotAt(now);
    if (dim) {
      if (aodForecast != weather || aodSlot != slot) {
        render(aodImage.getDc(), weather, slot, true);
        aodSlot = slot;
        aodForecast = weather;
      }
      dc.drawBitmap(47, 210, aodImage);
    } else {
      if ((activeForecast != weather || activeSlot != slot) && (!deferRender || activeSlot == null)) {
        render(activeImage.getDc(), weather, slot, false);
        activeSlot = slot;
        activeForecast = weather;
      }
      dc.drawBitmap(47, 210, activeImage);
    }
  }

  static function slotAt(now as Number) as Number {
    var secondsPerPixel = CloudForecast.SECONDS_PER_HOUR / HOUR;
    return (now + secondsPerPixel / 2) / secondsPerPixel;
  }

  static function windArrowX(index as Number) as Number {
    return WIND_ARROW_START + index * WIND_ARROW_STEP;
  }

  static function windArrowHour(slot as Number, index as Number) as Number {
    var offset = slot % HOUR;
    var baseHour = (slot - offset) * (HOUR_SECONDS / HOUR);
    var hourOffset = (offset + windArrowX(index)) / HOUR;
    return baseHour + hourOffset * HOUR_SECONDS;
  }

  static function windBarHeight(speed as Numeric) as Number {
    var s = speed.toFloat();
    if (s <= 0.0) {
      return 2;
    }
    if (s >= 16.0) {
      return 8;
    }
    var height = Math.round(1.5 + (s / 16.0) * 6.5).toNumber();
    return height < 2 ? 2 : height > 8 ? 8 : height;
  }

  static function windBarSpan(index as Number, offset as Number, dim as Boolean) as [Number, Number]? {
    var x0 = LEFT + index * HOUR - offset;
    var x1 = x0 + HOUR;
    var cx0 = x0 < LEFT ? LEFT : x0;
    var cx1 = x1 > LEFT + SPAN ? LEFT + SPAN : x1;
    if (cx1 <= cx0) {
      return null;
    }
    var width = cx1 - cx0;
    if (!dim && cx1 < LEFT + SPAN && width > 1) {
      width -= 1;
    }
    return [cx0, width];
  }

  (:debug)
  function cachedActiveSlot() as Number? {
    return activeSlot;
  }

  (:debug)
  function cachedAodSlot() as Number? {
    return aodSlot;
  }

  (:debug)
  function cachedActiveForecast() as WeatherModel? {
    return activeForecast;
  }

  private function render(
    dc as Dc,
    weather as WeatherModel,
    slot as Number,
    dim as Boolean
  ) as Void {
    var now = slot * (HOUR_SECONDS / HOUR);
    var offset = slot % HOUR;
    var hour = now - offset * (HOUR_SECONDS / HOUR);
    dc.setAntiAlias(true);
    dc.setColor(Tide.TRACK, Graphics.COLOR_BLACK);
    dc.clear();
    var cloud = weather.cloudForecast;
    var sun = weather.sun;
    if (sun != null) {
      var heights = computeHeights(sun, now);
      if (!dim) {
        drawSunGlow(dc, heights);
      }
      if (cloud != null) {
        drawSmoothClouds(dc, cloud, now, dim);
      }
      drawSun(dc, heights, dim);
    } else if (cloud != null) {
      drawSmoothClouds(dc, cloud, now, dim);
    }
    var hasWind = cloud != null && drawWindBars(dc, cloud, hour, offset, dim);
    if (!dim || !hasWind) {
      Tide.ink(dc, dim ? Tide.TRACK : 0x46505D, 1);
      dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    }
    updateTickHours(sun, hour);
    for (var j = 0; j <= 24; j++) {
      var x = LEFT + j * HOUR - offset;
      if (x >= LEFT && x <= LEFT + SPAN) {
        var localHour = tickHours[j];
        var timestamp = hour + j * HOUR_SECONDS;
        if (localHour == 0) {
          Tide.ink(dc, dim ? Tide.PEARL : Tide.PAPER, 1);
          if (hasWind) {
            dc.fillRectangle(x, HORIZON - 2, 2, 11);
          } else {
            dc.fillRectangle(x, HORIZON + 1, 2, 5);
          }
        } else if (localHour % 6 == 0) {
          Tide.ink(dc, Tide.SILVER, 1);
          if (hasWind) {
            dc.fillRectangle(x, HORIZON - 2, 1, 4);
          } else {
            dc.fillRectangle(x, HORIZON + 1, 1, 4);
          }
        } else if (!hasWind) {
          Tide.ink(dc, dim ? 0x404852 : 0x4B5561, 1);
          dc.fillRectangle(x, HORIZON + 2, 1, 2);
        }
        var probability = cloud == null ? null : cloud.probabilityAt(timestamp);
        if (probability != null && probability > 0) {
          drawRainBar(dc, x, Utils.scaleValue(probability, 100, 42), cloud.amountAt(timestamp), dim);
        }
      }
    }
    if (cloud != null) {
      drawWindArrows(dc, cloud, slot, dim);
    }
  }

  private function drawWindBars(
    dc as Dc,
    cloud as CloudForecast,
    hour as Number,
    offset as Number,
    dim as Boolean
  ) as Boolean {
    var hasWind = false;
    var prevY = -1;
    for (var j = 0; j <= 24; j++) {
      var span = windBarSpan(j, offset, dim);
      if (span == null) {
        continue;
      }
      var cx0 = span[0];
      var width = span[1];
      var speed = cloud.windSpeedAt(hour + j * HOUR_SECONDS);
      if (speed == null) {
        prevY = -1;
        continue;
      }
      hasWind = true;
      var height = windBarHeight(speed);
      if (dim) {
        var y = HORIZON + height;
        Tide.ink(dc, Tide.windColor(speed, true), 1);
        dc.fillRectangle(cx0, y, width, 1);
        if (prevY >= 0 && prevY != y && cx0 > LEFT) {
          var topY = prevY < y ? prevY : y;
          var botY = prevY > y ? prevY : y;
          dc.fillRectangle(cx0, topY, 1, botY - topY + 1);
        }
        prevY = y;
      } else {
        Tide.ink(dc, Tide.windColor(speed, false), 1);
        dc.fillRectangle(cx0, HORIZON + 1, width, height);
        if (height >= 3) {
          Tide.ink(dc, Tide.windColor(speed, true), 1);
          dc.fillRectangle(cx0, HORIZON + height, width, 1);
        }
      }
    }
    return hasWind;
  }

  private function drawWindArrows(
    dc as Dc,
    cloud as CloudForecast,
    slot as Number,
    dim as Boolean
  ) as Void {
    for (var k = 0; k < WIND_ARROW_COUNT; k++) {
      var timestamp = windArrowHour(slot, k);
      var direction = cloud.windDirectionAt(timestamp);
      if (direction == null) {
        continue;
      }
      var speed = cloud.windSpeedAt(timestamp);
      var color = speed != null ? Tide.windColor(speed, true) : Tide.PEARL;
      Tide.windDart(dc, LEFT + windArrowX(k), WIND_ARROW_Y, direction, color, dim);
    }
  }

  private function updateTickHours(sun as SunModel?, hour as Number) as Void {
    if (tickBaseHour == hour && tickSun == sun) {
      return;
    }
    var location = sun == null ? null : sun.location();
    tickHours = computeTickHours(location, hour);
    tickBaseHour = hour;
    tickSun = sun;
  }

  static function computeTickHours(location as Position.Location?, hour as Number) as Array<Number> {
    var result = new Array<Number>[25];
    var step = CloudForecast.SECONDS_PER_HOUR;
    var startInfo = localInfoAt(location, hour);
    var endInfo = localInfoAt(location, hour + 24 * step);
    if (startInfo.hour == endInfo.hour && startInfo.min == endInfo.min) {
      var baseHour = startInfo.hour;
      for (var j = 0; j <= 24; j++) {
        result[j] = (baseHour + j) % 24;
      }
    } else {
      for (var j = 0; j <= 24; j++) {
        result[j] = localHourAt(location, hour + j * step);
      }
    }
    return result;
  }

  private function computeHeights(sun as SunModel, now as Number) as Array<Float> {
    var count = SPAN / STEP + 1;
    var heights = new Array<Float>[count];
    for (var i = 0; i < count; i++) {
      heights[i] = heightAt(sun, now + i * STEP * HOUR_SECONDS / HOUR);
    }
    return heights;
  }

  private function drawRainBar(
    dc as Dc,
    x as Number,
    rain as Number,
    amount as Numeric?,
    dim as Boolean
  ) as Void {
    if (rain <= 0) {
      return;
    }
    var top = HORIZON - rain;
    var light = amount != null && amount < 0.5;
    var heavy = amount != null && amount > 2.0;

    if (dim) {
      var aodColor = light ? 0x7CC8E8 : heavy ? 0x2B7FD4 : Tide.RAIN;
      Tide.ink(dc, aodColor, 1);
      dc.fillRectangle(x, top, 1, rain);
      if (heavy && rain >= 3) {
        Tide.ink(dc, 0xB8ECFF, 1);
        dc.fillRectangle(x - 1, top, 3, 2);
      } else if (!light && rain >= 3) {
        Tide.ink(dc, Tide.RAIN_HI, 1);
        dc.fillRectangle(x, top, 1, 1);
      }
      return;
    }

    var width = light ? 2 : heavy ? 6 : 4;
    var fill = light ? 0x7CC8E8 : heavy ? 0x1E6BB8 : Tide.RAIN;
    var left = x - width / 2;
    Tide.ink(dc, Tide.INK, 1);
    dc.fillRectangle(left - 1, top - 1, width + 2, rain + 1);
    Tide.ink(dc, fill, 1);
    dc.fillRectangle(left, top, width, rain);
    if (heavy) {
      if (rain >= 3) {
        Tide.ink(dc, 0x4DA6E8, 1);
        dc.fillRectangle(left, top, 1, rain);
        Tide.ink(dc, 0xB8ECFF, 1);
        dc.fillRectangle(left, top, width, 2);
      }
    } else if (!light && rain >= 3) {
      Tide.ink(dc, Tide.RAIN_HI, 1);
      dc.fillRectangle(left, top, 1, rain);
    }
  }

  private function drawSunGlow(dc as Dc, heights as Array<Float>) as Void {
    var count = heights.size();
    var runStart = -1;
    for (var i = 0; i <= count; i++) {
      var above = i < count && heights[i] < HORIZON;
      if (above) {
        if (runStart < 0) {
          runStart = i;
        }
      } else if (runStart >= 0) {
        fillSunLobe(dc, heights, runStart, i - 1);
        runStart = -1;
      }
    }
  }

  private function fillSunLobe(dc as Dc, heights as Array<Float>, startIndex as Number, endIndex as Number) as Void {
    var length = endIndex - startIndex + 1;
    var points = new Array<[Numeric, Numeric]>[length + 2];
    var xStart = (LEFT + startIndex * STEP).toFloat();
    if (startIndex > 0) {
      var prev = heights[startIndex - 1];
      var curr = heights[startIndex];
      xStart = (LEFT + (startIndex - 1) * STEP).toFloat() + STEP.toFloat() * (prev - HORIZON) / (prev - curr);
    }
    var xEnd = (LEFT + endIndex * STEP).toFloat();
    if (endIndex < heights.size() - 1) {
      var curr = heights[endIndex];
      var next = heights[endIndex + 1];
      xEnd = (LEFT + endIndex * STEP).toFloat() + STEP.toFloat() * (HORIZON - curr) / (next - curr);
    }
    var minY = HORIZON.toFloat();
    points[0] = [xStart, HORIZON];
    for (var k = 0; k < length; k++) {
      var y = heights[startIndex + k];
      if (y < minY) {
        minY = y;
      }
      points[k + 1] = [LEFT + (startIndex + k) * STEP, y];
    }
    points[length + 1] = [xEnd, HORIZON];
    var bands = [0x663D0C, 0x432708, 0x241404];
    var top = Math.floor(minY).toNumber();
    var total = HORIZON - top;
    if (total <= 0) {
      return;
    }
    for (var b = 0; b < bands.size(); b++) {
      var y0 = top + (b * total) / bands.size();
      var y1 = top + ((b + 1) * total) / bands.size();
      if (y1 > y0) {
        dc.setClip(LEFT, y0, SPAN + 1, y1 - y0);
        Tide.ink(dc, bands[b], 1);
        dc.fillPolygon(points);
      }
    }
    dc.clearClip();
  }

  private function drawSmoothClouds(dc as Dc, cloud as CloudForecast, now as Number, dim as Boolean) as Void {
    var bodies = [0xA2ABB5, 0x858E99, 0x6A737E];
    var rims = [0xDFE5EC, 0xC2CBD4, 0xA6B0BC];
    var outlines = [0xCED6DF, 0xB1BAC4, 0x959FAA];
    var centers = [10.5, 25.5, 40.5];
    var count = SPAN / STEP + 1;
    var covers = new Array<Float>[count];
    var shift = 16;
    var hour = now - now % HOUR_SECONDS;
    var phase = now % HALF_HOUR;
    var before = cloudWeight(phase + HALF_HOUR);
    var after = cloudWeight(phase);
    var first = now - hour < HALF_HOUR ? 0 : -1;
    for (var layer = 0; layer < 3; layer++) {
      var center = centers[layer];
      var body = bodies[layer];
      var rim = rims[layer];
      var outline = outlines[layer];
      var previous = rawCover(cloud.at(hour - HOUR_SECONDS), shift);
      var current = rawCover(cloud.at(hour), shift);
      var nextHour = hour + HOUR_SECONDS;
      for (var i = first; i < count; i += 2) {
        var next = rawCover(cloud.at(nextHour), shift);
        nextHour += HOUR_SECONDS;
        if (i >= 0) {
          covers[i] = current < 0 ? -2.0 : interpolateCover(previous, current, before);
        }
        if (i + 1 < count) {
          covers[i + 1] = current < 0 ? -2.0 : interpolateCover(current, next, after);
        }
        previous = current;
        current = next;
      }
      var runStart = -1;
      for (var i = 0; i <= count; i++) {
        var cover = i < count ? covers[i] : -1.0;
        if (cover > 0.0) {
          if (runStart < 0) {
            runStart = i;
          }
          continue;
        }
        if (runStart >= 0) {
          if (dim) {
            strokeCloudRibbon(dc, covers, center, outline, runStart, i - 1);
          } else {
            fillCloudRibbon(dc, covers, center, body, rim, runStart, i - 1);
          }
          runStart = -1;
        }
        if (cover == -2.0) {
          var mx = LEFT + i * STEP;
          var x0 = i > 0 ? mx - STEP / 2 : mx;
          var x1 = i < count - 1 ? mx + STEP / 2 : LEFT + SPAN;
          Tide.ink(dc, Tide.TRACK, 1);
          dc.fillRectangle(x0, center.toNumber() - 1, x1 - x0, dim ? 1 : 2);
        }
      }
      shift -= 8;
    }
  }

  private function cloudHalfHeight(cover as Float) as Float {
    return 0.7 + (cover / 100.0) * 6.1;
  }

  private function strokeCloudRibbon(
    dc as Dc,
    covers as Array<Float>,
    center as Float,
    color as Number,
    startIndex as Number,
    endIndex as Number
  ) as Void {
    Tide.ink(dc, color, 1);
    var prevX = LEFT + startIndex * STEP;
    var prevHalf = cloudHalfHeight(covers[startIndex]);
    dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
    if (startIndex == endIndex) {
      return;
    }
    for (var idx = startIndex + 1; idx <= endIndex; idx++) {
      var x = LEFT + idx * STEP;
      var half = cloudHalfHeight(covers[idx]);
      dc.drawLine(prevX, center - prevHalf, x, center - half);
      dc.drawLine(prevX, center + prevHalf, x, center + half);
      prevX = x;
      prevHalf = half;
    }
    dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
  }

  private function fillCloudRibbon(
    dc as Dc,
    covers as Array<Float>,
    center as Float,
    body as Number,
    rim as Number,
    startIndex as Number,
    endIndex as Number
  ) as Void {
    if (startIndex == endIndex) {
      var x = LEFT + startIndex * STEP;
      var half = cloudHalfHeight(covers[startIndex]);
      var height = Math.round(half * 2.0).toNumber();
      var width = startIndex == SPAN / STEP ? 1 : STEP / 2;
      Tide.ink(dc, body, 1);
      dc.fillRectangle(x, Math.round(center - half).toNumber(), width, height < 1 ? 1 : height);
      return;
    }
    var chunk = 24;
    var segStart = startIndex;
    while (segStart <= endIndex) {
      var segEnd = segStart + chunk - 1;
      if (segEnd > endIndex) {
        segEnd = endIndex;
      }
      var length = segEnd - segStart + 1;
      var inkPoly = new Array<[Numeric, Numeric]>[length * 2];
      var bodyPoly = new Array<[Numeric, Numeric]>[length * 2];
      var rimPoly = new Array<[Numeric, Numeric]>[length * 2];
      for (var k = 0; k < length; k++) {
        var idx = segStart + k;
        var x = LEFT + idx * STEP;
        var half = cloudHalfHeight(covers[idx]);
        var topY = center - half;
        var botY = center + half;
        var rimH = half > 2.2 ? 2.0 : half;
        inkPoly[k] = [x, topY - 1.0];
        inkPoly[length * 2 - 1 - k] = [x, botY + 1.8];
        bodyPoly[k] = [x, topY];
        bodyPoly[length * 2 - 1 - k] = [x, botY];
        rimPoly[k] = bodyPoly[k];
        rimPoly[length * 2 - 1 - k] = [x, topY + rimH];
      }
      Tide.ink(dc, Tide.INK, 1);
      dc.fillPolygon(inkPoly);
      Tide.ink(dc, body, 1);
      dc.fillPolygon(bodyPoly);
      Tide.ink(dc, rim, 1);
      dc.fillPolygon(rimPoly);
      if (segEnd == endIndex) {
        break;
      }
      segStart = segEnd;
    }
  }

  private function cloudWeight(seconds as Number) as Float {
    var t = seconds.toFloat() / HOUR_SECONDS.toFloat();
    return 0.5 - 0.5 * Math.cos(Math.PI * t);
  }

  private function interpolateCover(a as Number, b as Number, weight as Float) as Float {
    if (a < 0) {
      return b.toFloat();
    }
    if (b < 0) {
      return a.toFloat();
    }
    return a.toFloat() + (b - a).toFloat() * weight;
  }

  private function rawCover(layers as Number?, shift as Number) as Number {
    if (layers == null) {
      return -1;
    }
    var value = (layers >> shift) & 255;
    return value == CloudForecast.MISSING ? -1 : value;
  }

  private function drawSun(dc as Dc, heights as Array<Float>, dim as Boolean) as Void {
    dc.setClip(LEFT, 0, SPAN + 1, HORIZON);
    if (!dim) {
      strokeSun(dc, heights, Tide.INK, 7);
    }
    strokeSun(dc, heights, Tide.SUN, dim ? 2 : 4);
    if (!dim) {
      strokeSun(dc, heights, Tide.SUN_HI, 1);
    }
    dc.clearClip();
  }

  private function strokeSun(dc as Dc, heights as Array<Float>, color as Number, width as Number) as Void {
    Tide.ink(dc, color, width);
    var y = heights[0];
    for (var i = 1; i < heights.size(); i++) {
      var next = heights[i];
      if (y <= HORIZON || next <= HORIZON) {
        dc.drawLine(LEFT + (i - 1) * STEP, y, LEFT + i * STEP, next);
      }
      y = next;
    }
  }

  private static function localInfoAt(location as Position.Location?, timestamp as Number) as Gregorian.Info {
    var moment = new Time.Moment(timestamp);
    if (location != null) {
      var local = Gregorian.localMoment(location, moment);
      if (local != null) {
        return Gregorian.info(local, Time.FORMAT_SHORT);
      }
    }
    return Gregorian.info(moment, Time.FORMAT_SHORT);
  }

  static function localHourAt(location as Position.Location?, timestamp as Number) as Number {
    return localInfoAt(location, timestamp).hour;
  }

  private function heightAt(sun as SunModel, time as Number) as Float {
    var elevation = sun.height(time);
    return HORIZON - 42.0 * (elevation > 1.0 ? 1.0 : elevation);
  }
}
