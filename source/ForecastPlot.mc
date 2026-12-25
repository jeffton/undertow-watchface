import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Time;
import Toybox.Time.Gregorian;

class ForecastPlot {
  private const HORIZON as Number = 49;
  private const LEFT as Number = 4;
  private const HOUR as Number = 12;
  private const SPAN as Number = 24 * HOUR;
  private const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private const STEP as Number = 6;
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
    activeImage = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 56}).get() as BufferedBitmap;
    aodImage = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 56}).get() as BufferedBitmap;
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
    var info = normalizeSlot(now);
    var hour = info[0];
    var offset = info[1];
    var slot = info[2];
    var renderNow = hour + offset * (HOUR_SECONDS / HOUR);
    if (dim) {
      if (aodForecast != weather || aodSlot != slot) {
        render(aodImage.getDc(), weather, renderNow, hour, offset, true);
        aodSlot = slot;
        aodForecast = weather;
      }
      dc.drawBitmap(47, 213, aodImage);
    } else {
      if ((activeForecast != weather || activeSlot != slot) && (!deferRender || activeSlot == null)) {
        render(activeImage.getDc(), weather, renderNow, hour, offset, false);
        activeSlot = slot;
        activeForecast = weather;
      }
      dc.drawBitmap(47, 213, activeImage);
    }
  }

  static function normalizeSlot(now as Number) as [Number, Number, Number] {
    var step = CloudForecast.SECONDS_PER_HOUR;
    var pixels = 12;
    var hour = now - now % step;
    var offset = Utils.scaleValue(now - hour, step, pixels);
    if (offset >= pixels) {
      hour += step;
      offset = 0;
    }
    var slot = (hour / step) * pixels + offset;
    return [hour, offset, slot];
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
    now as Number,
    hour as Number,
    offset as Number,
    dim as Boolean
  ) as Void {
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
    Tide.ink(dc, dim ? Tide.TRACK : 0x46505D, 1);
    dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    updateTickHours(sun, hour);
    for (var j = 0; j <= 24; j++) {
      var x = LEFT + j * HOUR - offset;
      if (x >= LEFT && x <= LEFT + SPAN) {
        var localHour = tickHours[j];
        if (localHour == 0) {
          Tide.ink(dc, dim ? Tide.PEARL : Tide.PAPER, 1);
          dc.fillRectangle(x, HORIZON + 1, 2, 5);
        } else if (localHour % 6 == 0) {
          Tide.ink(dc, Tide.SILVER, 1);
          dc.fillRectangle(x, HORIZON + 1, 1, 4);
        } else {
          Tide.ink(dc, dim ? 0x404852 : 0x4B5561, 1);
          dc.fillRectangle(x, HORIZON + 2, 1, 2);
        }
        var probability = cloud == null ? null : cloud.probabilityAt(hour + j * HOUR_SECONDS);
        if (probability != null && probability > 0) {
          drawRainBar(dc, x, Utils.scaleValue(probability, 100, 42), dim);
        }
      }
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

  private function drawRainBar(dc as Dc, x as Number, rain as Number, dim as Boolean) as Void {
    if (rain <= 0) {
      return;
    }
    var top = HORIZON - rain;
    if (dim) {
      Tide.ink(dc, Tide.RAIN, 1);
      dc.fillRectangle(x - 1, top, 2, rain);
      return;
    }
    var width = 4;
    Tide.ink(dc, Tide.INK, 1);
    dc.fillRectangle(x - width / 2 - 1, top - 1, width + 2, rain + 1);
    Tide.ink(dc, Tide.RAIN, 1);
    dc.fillRectangle(x - width / 2, top, width, rain);
    if (rain >= 3) {
      Tide.ink(dc, Tide.RAIN_HI, 1);
      dc.fillRectangle(x - width / 2, top, 1, rain);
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
    var bodies = [0x828B96, 0x5E6670, 0x404750];
    var rims = [0xC6CFD9, 0x98A2AD, 0x717A85];
    var outlines = [0xB4BDC7, 0x89929D, 0x626B75];
    var centers = [10.0, 24.0, 38.0];
    var count = SPAN / STEP + 1;
    var covers = new Array<Float>[count];
    var shift = 16;
    for (var layer = 0; layer < 3; layer++) {
      var center = centers[layer];
      var body = bodies[layer];
      var rim = rims[layer];
      var outline = outlines[layer];
      for (var i = 0; i < count; i++) {
        covers[i] = sampleCover(cloud, now + i * STEP * HOUR_SECONDS / HOUR, shift);
      }
      var runStart = -1;
      for (var i = 0; i <= count; i++) {
        var cover = i < count ? covers[i] : -1.0;
        if (cover == -2.0) {
          if (runStart >= 0) {
            if (dim) {
              strokeCloudRibbon(dc, covers, center, outline, runStart, i - 1);
            } else {
              fillCloudRibbon(dc, covers, center, body, rim, runStart, i - 1);
            }
            runStart = -1;
          }
          var mx = LEFT + i * STEP;
          var x0 = i > 0 ? mx - STEP / 2 : mx;
          var x1 = i < count - 1 ? mx + STEP / 2 : LEFT + SPAN;
          Tide.ink(dc, Tide.TRACK, 1);
          dc.fillRectangle(x0, center.toNumber() - 1, x1 - x0, dim ? 1 : 2);
        } else if (cover > 0.0) {
          if (runStart < 0) {
            runStart = i;
          }
        } else if (runStart >= 0) {
          if (dim) {
            strokeCloudRibbon(dc, covers, center, outline, runStart, i - 1);
          } else {
            fillCloudRibbon(dc, covers, center, body, rim, runStart, i - 1);
          }
          runStart = -1;
        }
      }
      shift -= 8;
    }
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
    var prevCover = covers[startIndex];
    if (prevCover < 0.0) {
      prevCover = 0.0;
    }
    var prevHalf = 0.7 + (prevCover / 100.0) * 5.6;
    if (startIndex == endIndex) {
      dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
      return;
    }
    dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
    for (var idx = startIndex + 1; idx <= endIndex; idx++) {
      var x = LEFT + idx * STEP;
      var cover = covers[idx];
      if (cover < 0.0) {
        cover = 0.0;
      }
      var half = 0.7 + (cover / 100.0) * 5.6;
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
      var cover = covers[startIndex];
      if (cover < 0.0) {
        cover = 0.0;
      }
      var half = 0.7 + (cover / 100.0) * 5.6;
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
        var cover = covers[idx];
        if (cover < 0.0) {
          cover = 0.0;
        }
        var half = 0.7 + (cover / 100.0) * 5.6;
        var topY = center - half;
        var botY = center + half;
        var rimH = half > 2.2 ? 2.0 : half;
        inkPoly[k] = [x, topY - 1.0];
        inkPoly[length * 2 - 1 - k] = [x, botY + 1.8];
        bodyPoly[k] = [x, topY];
        bodyPoly[length * 2 - 1 - k] = [x, botY];
        rimPoly[k] = [x, topY];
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

  private function sampleCover(cloud as CloudForecast, time as Number, shift as Number) as Float {
    var baseHour = time - time % HOUR_SECONDS;
    var current = rawCover(cloud.at(baseHour), shift);
    if (current < 0) {
      return -2.0;
    }
    var centerA = baseHour + HOUR_SECONDS / 2;
    var h0 = time < centerA ? baseHour - HOUR_SECONDS : baseHour;
    var h1 = h0 + HOUR_SECONDS;
    var c0 = h0 == baseHour ? current : rawCover(cloud.at(h0), shift);
    var c1 = h1 == baseHour ? current : rawCover(cloud.at(h1), shift);
    if (c0 < 0 || c1 < 0) {
      return current.toFloat();
    }
    var t = (time - (h0 + HOUR_SECONDS / 2)).toFloat() / HOUR_SECONDS.toFloat();
    if (t < 0.0) {
      t = 0.0;
    } else if (t > 1.0) {
      t = 1.0;
    }
    var smooth = 0.5 - 0.5 * Math.cos(Math.PI * t);
    return c0.toFloat() + (c1 - c0).toFloat() * smooth;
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
