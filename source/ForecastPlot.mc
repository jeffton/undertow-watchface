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
  private static const HOURS as Number = 24;
  private static const SPAN as Number = HOURS * HOUR;
  private static const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private static const STEP as Number = HOUR / 2;
  private static const SAMPLE_COUNT as Number = HOURS * 2 + 1;
  static const WIND_ARROW_COUNT as Number = 8;
  private static const WIND_ARROW_STEP as Number = SPAN / WIND_ARROW_COUNT;
  private static const WIND_ARROW_START as Number = WIND_ARROW_STEP / 2;
  private const WIND_ARROW_Y as Number = HORIZON + 15;
  private var activeImage as BufferedBitmap;
  private var aodImage as BufferedBitmap;
  private var activeForecast as WeatherModel?;
  private var activeHour as Number?;
  private var aodForecast as WeatherModel?;
  private var aodHour as Number?;
  private var tickBaseHour as Number?;
  private var tickSun as SunModel?;
  private var tickHours as Array<Number> = new Array<Number>[HOURS + 1];
  private var heightsHour as Number = 0;
  private var heightsSun as SunModel?;
  private var solarSamples as Array<Float> = new Array<Float>[SAMPLE_COUNT];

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
    var hour = now - now % HOUR_SECONDS;
    if (dim) {
      if (aodHour != hour || aodForecast != weather) {
        render(aodImage.getDc(), weather, hour, true);
        aodHour = hour;
        aodForecast = weather;
      }
      dc.drawBitmap(47, 210, aodImage);
    } else {
      if (activeHour != hour || (activeForecast != weather && !deferRender)) {
        render(activeImage.getDc(), weather, hour, false);
        activeHour = hour;
        activeForecast = weather;
      }
      dc.drawBitmap(47, 210, activeImage);
    }
  }

  static function windArrowX(index as Number) as Number {
    return WIND_ARROW_START + index * WIND_ARROW_STEP;
  }

  static function windArrowHour(hour as Number, index as Number) as Number {
    return hour + (windArrowX(index) / HOUR) * HOUR_SECONDS;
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

  (:debug)
  function cachedActiveHour() as Number? {
    return activeHour;
  }

  (:debug)
  function cachedAodHour() as Number? {
    return aodHour;
  }

  (:debug)
  function cachedActiveForecast() as WeatherModel? {
    return activeForecast;
  }

  private function render(dc as Dc, weather as WeatherModel, hour as Number, dim as Boolean) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.TRACK, Graphics.COLOR_BLACK);
    dc.clear();
    var cloud = weather.cloudForecast;
    var sun = weather.sun;
    var heights = sun == null ? null : solarHeights(sun, hour);
    if (heights != null && !dim) {
      drawSunGlow(dc, heights);
    }
    if (cloud != null) {
      drawSmoothClouds(dc, cloud, hour, dim);
    }
    if (heights != null) {
      drawSun(dc, heights, dim);
    }
    var hasWind = cloud != null && drawWindBars(dc, cloud, hour, dim);
    if (!dim || !hasWind) {
      Tide.ink(dc, dim ? Tide.TRACK : 0x46505D, 1);
      dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    }
    updateTickHours(sun, hour);
    for (var j = 0; j <= HOURS; j++) {
      var x = LEFT + j * HOUR;
      drawHourMarker(dc, x, tickHours[j], hasWind, dim);
      if (cloud != null && j < HOURS) {
        var timestamp = hour + j * HOUR_SECONDS;
        var probability = cloud.probabilityAt(timestamp);
        var height = probability == null ? 0 : Utils.scaleValue(probability, 100, 42);
        var amount = cloud.amountAt(timestamp);
        if (height > 0 || (amount != null && amount > 0)) {
          drawRainBar(dc, x, height, amount, dim);
        }
      }
    }
    if (cloud != null) {
      drawWindArrows(dc, cloud, hour, dim);
    }
  }

  private function drawHourMarker(dc as Dc, x as Number, localHour as Number, hasWind as Boolean, dim as Boolean) as Void {
    if (localHour == 0) {
      Tide.ink(dc, dim ? Tide.PEARL : Tide.PAPER, 1);
      dc.fillRectangle(x, HORIZON + (hasWind ? -2 : 1), 2, hasWind ? 11 : 5);
    } else if (localHour % 6 == 0) {
      Tide.ink(dc, Tide.SILVER, 1);
      dc.fillRectangle(x, HORIZON + (hasWind ? -2 : 1), 1, 4);
    } else if (!hasWind) {
      Tide.ink(dc, dim ? 0x404852 : 0x4B5561, 1);
      dc.fillRectangle(x, HORIZON + 2, 1, 2);
    }
  }

  private function drawWindBars(dc as Dc, cloud as CloudForecast, hour as Number, dim as Boolean) as Boolean {
    var hasWind = false;
    var prevY = -1;
    for (var j = 0; j < HOURS; j++) {
      var x = LEFT + j * HOUR;
      var width = dim || j == HOURS - 1 ? HOUR : HOUR - 1;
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
        dc.fillRectangle(x, y, width, 1);
        if (prevY >= 0 && prevY != y) {
          var topY = prevY < y ? prevY : y;
          var botY = prevY > y ? prevY : y;
          dc.fillRectangle(x, topY, 1, botY - topY + 1);
        }
        prevY = y;
      } else {
        Tide.ink(dc, Tide.windColor(speed, false), 1);
        dc.fillRectangle(x, HORIZON + 1, width, height);
        if (height >= 3) {
          Tide.ink(dc, Tide.windColor(speed, true), 1);
          dc.fillRectangle(x, HORIZON + height, width, 1);
        }
      }
    }
    return hasWind;
  }

  private function drawWindArrows(
    dc as Dc,
    cloud as CloudForecast,
    hour as Number,
    dim as Boolean
  ) as Void {
    for (var k = 0; k < WIND_ARROW_COUNT; k++) {
      var timestamp = windArrowHour(hour, k);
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
    if (tickBaseHour == hour && (tickSun == sun || (sun != null && sun.samePosition(tickSun)))) {
      return;
    }
    var location = sun == null ? null : sun.location();
    tickHours = computeTickHours(location, hour);
    tickBaseHour = hour;
    tickSun = sun;
  }

  static function computeTickHours(location as Position.Location?, hour as Number) as Array<Number> {
    var result = new Array<Number>[HOURS + 1];
    var startInfo = localInfoAt(location, hour);
    var endInfo = localInfoAt(location, hour + HOURS * HOUR_SECONDS);
    if (startInfo.hour == endInfo.hour && startInfo.min == endInfo.min) {
      var baseHour = startInfo.hour;
      for (var j = 0; j <= HOURS; j++) {
        result[j] = (baseHour + j) % 24;
      }
    } else {
      for (var j = 0; j <= HOURS; j++) {
        result[j] = localHourAt(location, hour + j * HOUR_SECONDS);
      }
    }
    return result;
  }

  function solarHeights(sun as SunModel, hour as Number) as Array<Float> {
    var start = 0;
    if (sun.samePosition(heightsSun)) {
      if (hour == heightsHour) {
        return solarSamples;
      }
      if (hour == heightsHour + HOUR_SECONDS) {
        start = SAMPLE_COUNT - 2;
        for (var i = 0; i < start; i++) {
          solarSamples[i] = solarSamples[i + 2];
        }
      }
    }
    for (var i = start; i < SAMPLE_COUNT; i++) {
      solarSamples[i] = heightAt(sun, hour + i * (HOUR_SECONDS / 2));
    }
    heightsHour = hour;
    heightsSun = sun;
    return solarSamples;
  }

  private function drawRainBar(
    dc as Dc,
    x as Number,
    rain as Number,
    amount as Numeric?,
    dim as Boolean
  ) as Void {
    var top = HORIZON - rain;
    var light = amount != null && amount < 0.5;
    var heavy = amount != null && amount > 2.0;
    if (rain == 0) {
      var dash = light ? 4 : heavy ? 8 : 6;
      Tide.ink(dc, light ? 0x7CC8E8 : heavy ? 0x2B7FD4 : Tide.RAIN, 1);
      dc.fillRectangle(x - dash / 2, HORIZON - 4, dash, 2);
      return;
    }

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

  private function drawSmoothClouds(dc as Dc, cloud as CloudForecast, hour as Number, dim as Boolean) as Void {
    var bodies = [0xA2ABB5, 0x858E99, 0x6A737E];
    var rims = [0xDFE5EC, 0xC2CBD4, 0xA6B0BC];
    var outlines = [0xCED6DF, 0xB1BAC4, 0x959FAA];
    var centers = [10.5, 25.5, 40.5];
    var covers = new Array<Float>[SAMPLE_COUNT];
    var shift = 16;
    for (var layer = 0; layer < 3; layer++) {
      var center = centers[layer];
      var body = bodies[layer];
      var rim = rims[layer];
      var outline = outlines[layer];
      var previous = rawCover(cloud.at(hour - HOUR_SECONDS), shift);
      for (var i = 0; i < HOURS; i++) {
        var current = rawCover(cloud.at(hour + i * HOUR_SECONDS), shift);
        covers[2 * i] = i == 0 && current < 0 ? -1.0 : cloudBoundary(previous, current);
        covers[2 * i + 1] = current.toFloat();
        previous = current;
      }
      var next = rawCover(cloud.at(hour + HOURS * HOUR_SECONDS), shift);
      covers[SAMPLE_COUNT - 1] = previous < 0 ? -1.0 : cloudBoundary(previous, next);
      drawCloudLayer(dc, covers, center, body, rim, outline, dim);
      shift -= 8;
    }
  }

  private function drawCloudLayer(
    dc as Dc,
    covers as Array<Float>,
    center as Float,
    body as Number,
    rim as Number,
    outline as Number,
    dim as Boolean
  ) as Void {
    var first = -1;
    for (var i = 0; i <= SAMPLE_COUNT; i++) {
      var cover = i < SAMPLE_COUNT ? covers[i] : -1.0;
      if (cover > 0.0) {
        if (first < 0) {
          first = i > 0 && covers[i - 1] == 0.0 ? i - 1 : i;
        }
      } else if (first >= 0) {
        var last = cover == 0.0 ? i : i - 1;
        if (dim) {
          strokeCloudRibbon(dc, covers, center, outline, first, last);
        } else {
          fillCloudRibbon(dc, covers, center, body, rim, first, last);
        }
        first = -1;
      }
      if (cover < 0.0 && i % 2 == 1) {
        Tide.ink(dc, Tide.TRACK, 1);
        dc.fillRectangle(LEFT + (i / 2) * HOUR, center.toNumber() - 1, HOUR, dim ? 1 : 2);
      }
    }
  }

  private function cloudHalfHeight(cover as Float) as Float {
    return cover == 0.0 ? 0.0 : 0.7 + (cover / 100.0) * 6.1;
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
    if (prevHalf > 0.0) {
      dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
    }
    for (var idx = startIndex + 1; idx <= endIndex; idx++) {
      var x = LEFT + idx * STEP;
      var half = cloudHalfHeight(covers[idx]);
      dc.drawLine(prevX, center - prevHalf, x, center - half);
      dc.drawLine(prevX, center + prevHalf, x, center + half);
      prevX = x;
      prevHalf = half;
    }
    if (prevHalf > 0.0) {
      dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
    }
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
    var chunk = 24;
    var segStart = startIndex;
    while (segStart < endIndex) {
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
        inkPoly[k] = [x, half > 0.0 ? topY - 1.0 : topY];
        inkPoly[length * 2 - 1 - k] = [x, half > 0.0 ? botY + 1.8 : botY];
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

  private function cloudBoundary(previous as Number, current as Number) as Float {
    return previous < 0 ? current.toFloat() : current < 0 ? previous.toFloat() : (previous + current) / 2.0;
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
