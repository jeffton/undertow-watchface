import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class ForecastPlot {
  private const HORIZON as Number = 53;
  private const LEFT as Number = 4;
  private const HOUR as Number = 27;
  private const SPAN as Number = 12 * HOUR;
  private const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private const STEP as Number = 6;
  private var image as BufferedBitmap;
  private var forecast as WeatherModel?;
  private var minute as Number?;
  private var sleeping as Boolean = false;

  function initialize() {
    image = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 61}).get() as BufferedBitmap;
  }

  function draw(dc as Dc, weather as WeatherModel, now as Number, dim as Boolean) as Void {
    if (weather.sun == null && weather.cloudForecast == null) {
      return;
    }
    if (forecast != weather || minute != now / 60 || sleeping != dim) {
      sleeping = dim;
      render(image.getDc(), weather, now);
      minute = now / 60;
      forecast = weather;
    }
    if (!dim) {
      Tide.drawCelPanel(dc, 24, 203, 342, 68, 12, 0x0C1016, Tide.RIM, 3, 3);
    } else {
      Tide.ink(dc, 0x2C333B, 1);
      dc.drawRoundedRectangle(24, 203, 342, 68, 12);
    }
    dc.drawBitmap(29, 206, image);
  }

  private function render(dc as Dc, weather as WeatherModel, now as Number) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.TRACK, sleeping ? Graphics.COLOR_BLACK : 0x0C1016);
    dc.clear();
    var hour = now - now % HOUR_SECONDS;
    var cloud = weather.cloudForecast;
    var sun = weather.sun;
    var offset = Utils.scaleValue(now - hour, HOUR_SECONDS, HOUR);
    if (!sleeping && sun != null) {
      drawSunGlow(dc, sun, now);
    }
    if (cloud != null) {
      drawSmoothClouds(dc, cloud, now);
    }
    if (sun != null) {
      drawSun(dc, sun, now);
    }
    Tide.ink(dc, sleeping ? Tide.TRACK : 0x3D4652, 1);
    dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    for (var j = 0; j <= 12; j++) {
      var x = LEFT + j * HOUR - offset;
      if (x >= LEFT && x <= LEFT + SPAN) {
        Tide.ink(dc, Tide.MUTED, 1);
        dc.fillCircle(x, HORIZON + 4, 1);
        var probability = cloud == null ? null : cloud.probabilityAt(hour + j * HOUR_SECONDS);
        if (probability != null && probability > 0) {
          drawRainBar(dc, x, Utils.scaleValue(probability, 100, 45));
        }
      }
    }
  }

  private function drawRainBar(dc as Dc, x as Number, rain as Number) as Void {
    if (rain <= 0) {
      return;
    }
    var top = HORIZON - rain;
    if (sleeping) {
      Tide.ink(dc, Tide.RAIN, 1);
      dc.fillRectangle(x - 1, top, 2, rain);
      return;
    }
    var width = 7;
    dc.setClip(x - 5, top - 1, 10, rain + 1);
    Tide.ink(dc, Tide.INK, 1);
    dc.fillRoundedRectangle(x - width / 2 - 1, top - 1, width + 2, rain + 4, 4);
    Tide.ink(dc, Tide.RAIN, 1);
    dc.fillRoundedRectangle(x - width / 2, top, width, rain + 3, 3);
    if (rain >= 4) {
      Tide.ink(dc, Tide.RAIN_HI, 1);
      dc.fillRoundedRectangle(x - width / 2 + 1, top + 1, 2, rain, 1);
    }
    dc.clearClip();
  }

  private function drawSunGlow(dc as Dc, sun as SunModel, now as Number) as Void {
    var count = SPAN / STEP + 1;
    var points = new Array<[Numeric, Numeric]>[count + 2];
    var lit = false;
    var minY = HORIZON.toFloat();
    points[0] = [LEFT, HORIZON];
    for (var i = 0; i < count; i++) {
      var x = i * STEP;
      var y = heightAt(sun, now + x * HOUR_SECONDS / HOUR);
      if (y < HORIZON) {
        lit = true;
        if (y < minY) {
          minY = y;
        }
      } else {
        y = HORIZON.toFloat();
      }
      points[i + 1] = [LEFT + x, y];
    }
    points[count + 1] = [LEFT + SPAN, HORIZON];
    if (!lit) {
      return;
    }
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

  private function drawSmoothClouds(dc as Dc, cloud as CloudForecast, now as Number) as Void {
    var bodies = [0x828B96, 0x5E6670, 0x404750];
    var rims = [0xC6CFD9, 0x98A2AD, 0x717A85];
    var outlines = [0xB4BDC7, 0x89929D, 0x626B75];
    var centers = [11.0, 26.0, 41.0];
    var count = SPAN / STEP + 1;
    var shift = 16;
    for (var layer = 0; layer < 3; layer++) {
      var center = centers[layer];
      var body = bodies[layer];
      var rim = rims[layer];
      var outline = outlines[layer];
      var runStart = -1;
      for (var i = 0; i <= count; i++) {
        var cover = i < count ? sampleCover(cloud, now + i * STEP * HOUR_SECONDS / HOUR, shift) : -1.0;
        if (cover == -2.0) {
          if (runStart >= 0) {
            if (sleeping) {
              strokeCloudRibbon(dc, cloud, now, shift, center, outline, runStart, i - 1);
            } else {
              fillCloudRibbon(dc, cloud, now, shift, center, body, rim, runStart, i - 1);
            }
            runStart = -1;
          }
          var mx = LEFT + i * STEP;
          var x0 = i > 0 ? mx - STEP / 2 : mx;
          var x1 = i < count - 1 ? mx + STEP / 2 : LEFT + SPAN;
          Tide.ink(dc, Tide.TRACK, 1);
          dc.fillRectangle(x0, center.toNumber() - 1, x1 - x0, sleeping ? 1 : 2);
        } else if (cover > 0.0) {
          if (runStart < 0) {
            runStart = i;
          }
        } else if (runStart >= 0) {
          if (sleeping) {
            strokeCloudRibbon(dc, cloud, now, shift, center, outline, runStart, i - 1);
          } else {
            fillCloudRibbon(dc, cloud, now, shift, center, body, rim, runStart, i - 1);
          }
          runStart = -1;
        }
      }
      shift -= 8;
    }
  }

  private function strokeCloudRibbon(
    dc as Dc,
    cloud as CloudForecast,
    now as Number,
    shift as Number,
    center as Float,
    color as Number,
    startIndex as Number,
    endIndex as Number
  ) as Void {
    Tide.ink(dc, color, 1);
    var prevX = LEFT + startIndex * STEP;
    var prevCover = sampleCover(cloud, now + startIndex * STEP * HOUR_SECONDS / HOUR, shift);
    if (prevCover < 0.0) {
      prevCover = 0.0;
    }
    var prevHalf = 0.8 + (prevCover / 100.0) * 6.0;
    if (startIndex == endIndex) {
      dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
      return;
    }
    dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
    for (var idx = startIndex + 1; idx <= endIndex; idx++) {
      var x = LEFT + idx * STEP;
      var cover = sampleCover(cloud, now + idx * STEP * HOUR_SECONDS / HOUR, shift);
      if (cover < 0.0) {
        cover = 0.0;
      }
      var half = 0.8 + (cover / 100.0) * 6.0;
      dc.drawLine(prevX, center - prevHalf, x, center - half);
      dc.drawLine(prevX, center + prevHalf, x, center + half);
      prevX = x;
      prevHalf = half;
    }
    dc.drawLine(prevX, center - prevHalf, prevX, center + prevHalf);
  }

  private function fillCloudRibbon(
    dc as Dc,
    cloud as CloudForecast,
    now as Number,
    shift as Number,
    center as Float,
    body as Number,
    rim as Number,
    startIndex as Number,
    endIndex as Number
  ) as Void {
    if (startIndex == endIndex) {
      var x = LEFT + startIndex * STEP;
      var cover = sampleCover(cloud, now + startIndex * STEP * HOUR_SECONDS / HOUR, shift);
      if (cover < 0.0) {
        cover = 0.0;
      }
      var half = 0.8 + (cover / 100.0) * 6.0;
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
        var cover = sampleCover(cloud, now + idx * STEP * HOUR_SECONDS / HOUR, shift);
        if (cover < 0.0) {
          cover = 0.0;
        }
        var half = 0.8 + (cover / 100.0) * 6.0;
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

  private function drawSun(dc as Dc, sun as SunModel, now as Number) as Void {
    dc.setClip(LEFT, 0, SPAN + 1, HORIZON);
    if (!sleeping) {
      strokeSun(dc, sun, now, Tide.INK, 7);
    }
    strokeSun(dc, sun, now, Tide.SUN, sleeping ? 2 : 4);
    if (!sleeping) {
      strokeSun(dc, sun, now, Tide.SUN_HI, 1);
    }
    dc.clearClip();
  }

  private function strokeSun(dc as Dc, sun as SunModel, now as Number, color as Number, width as Number) as Void {
    Tide.ink(dc, color, width);
    var y = heightAt(sun, now);
    for (var x = STEP; x <= SPAN; x += STEP) {
      var next = heightAt(sun, now + x * HOUR_SECONDS / HOUR);
      if (y <= HORIZON || next <= HORIZON) {
        dc.drawLine(LEFT + x - STEP, y, LEFT + x, next);
      }
      y = next;
    }
  }

  private function heightAt(sun as SunModel, time as Number) as Float {
    var elevation = sun.height(time);
    return HORIZON - 45.0 * (elevation > 1.0 ? 1.0 : elevation);
  }
}
