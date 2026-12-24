import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class DaylightGraph {
  const LEFT as Number = 3;
  const WIDTH as Number = 128;
  const TOP as Number = 103;
  const BAND_HEIGHT as Number = 8;
  const BOTTOM as Number = TOP + 3 * BAND_HEIGHT;
  const CORE_THICKNESS as Number = 2;
  const OUTLINE as Number = 2;
  const HORIZON as Number = BOTTOM - CORE_THICKNESS;
  const WINDOW_SECONDS as Number = 12 * 3600;
  private const SAMPLE_STEP as Number = 4;

  private var sampledSun as SunModel?;
  private var sampledMinute as Number?;
  private var crests as ByteArray = new [WIDTH]b;
  private var hasDaylight as Boolean = false;

  function initialize() {}

  function draw(dc as Dc, weather as WeatherModel, now as Number) as Void {
    var sun = weather.sun;
    var clouds = weather.cloudForecast;
    if (sun == null && clouds == null) {
      return;
    }

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    if (clouds != null) {
      drawForecast(dc, clouds, now);
    }
    if (sun != null) {
      drawSun(dc, sun, now);
    }
    if (clouds != null) {
      drawRain(dc, clouds, now);
    }
  }

  private function drawRain(dc as Dc, clouds as CloudForecast, now as Number) as Void {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = (now + hour - 1) / hour * hour;
    for (var timestamp = start; timestamp < now + WINDOW_SECONDS; timestamp += hour) {
      var probability = clouds.probabilityAt(timestamp);
      if (probability == null) {
        continue;
      }
      var clamped = probability.toFloat();
      if (clamped < 0.0) {
        clamped = 0.0;
      } else if (clamped > 100.0) {
        clamped = 100.0;
      }
      var height = Utils.scaleValue(clamped, 100, HORIZON - TOP);
      if (height <= 0) {
        continue;
      }
      var column = Utils.scaleValue(timestamp - now, WINDOW_SECONDS, WIDTH - 1);
      var x = LEFT + (column > WIDTH - 2 ? WIDTH - 2 : column);
      var y = BOTTOM - height;
      var outlineLeft = x - OUTLINE < LEFT ? LEFT : x - OUTLINE;
      var outlineRight = x + CORE_THICKNESS + OUTLINE;
      if (outlineRight > LEFT + WIDTH) {
        outlineRight = LEFT + WIDTH;
      }
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      dc.fillRectangle(outlineLeft, y - OUTLINE, outlineRight - outlineLeft, height + OUTLINE);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.fillRectangle(x, y, CORE_THICKNESS, height);
    }
  }

  private function columnTime(now as Number, column as Number) as Number {
    return now + column * WINDOW_SECONDS / (WIDTH - 1);
  }

  private function drawForecast(dc as Dc, clouds as CloudForecast, now as Number) as Void {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var span = WIDTH - 1;
    var col = 0;
    while (col < WIDTH) {
      var timestamp = now + col * WINDOW_SECONDS / span;
      var cloudTime = col == span ? timestamp - 1 : timestamp;
      var hourEnd = (cloudTime / hour + 1) * hour;
      var nextCol = col + 1;
      while (nextCol < WIDTH) {
        var nextTs = now + nextCol * WINDOW_SECONDS / span;
        var nextCloudTime = nextCol == span ? nextTs - 1 : nextTs;
        if (nextCloudTime >= hourEnd) {
          break;
        }
        nextCol++;
      }
      drawCloudSpan(dc, col, nextCol - col, clouds.at(cloudTime));
      col = nextCol;
    }
  }

  private function drawCloudSpan(dc as Dc, startCol as Number, runWidth as Number, layers as Number?) as Void {
    var x = LEFT + startCol;
    for (var layer = 0; layer < 3; layer++) {
      var center = TOP + layer * BAND_HEIGHT + BAND_HEIGHT / 2;
      var coverage = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
      if (coverage == CloudForecast.MISSING) {
        for (var c = startCol; c < startCol + runWidth; c++) {
          dc.fillRectangle(LEFT + c, center + (c & 1), 1, 1);
        }
      } else if (coverage > 0) {
        var rounded = (coverage * BAND_HEIGHT + 50) / 100;
        var thickness = rounded == 0 ? 1 : rounded;
        dc.fillRectangle(x, center - thickness / 2, runWidth, thickness);
      }
    }
  }

  private function sampleSun(sun as SunModel, now as Number) as Void {
    var minute = now / 60;
    if (sampledSun == sun && sampledMinute == minute) {
      return;
    }
    sampledSun = sun;
    sampledMinute = minute;
    hasDaylight = false;
    var range = HORIZON - TOP;
    var prevCol = 0;
    var prevHeight = sun.height(columnTime(now, 0));
    setCrest(0, prevHeight, range);
    while (prevCol < WIDTH - 1) {
      var nextCol = prevCol + SAMPLE_STEP;
      if (nextCol >= WIDTH) {
        nextCol = WIDTH - 1;
      }
      var nextHeight = sun.height(columnTime(now, nextCol));
      var span = (nextCol - prevCol).toFloat();
      for (var col = prevCol + 1; col < nextCol; col++) {
        var t = (col - prevCol) / span;
        setCrest(col, prevHeight + t * (nextHeight - prevHeight), range);
      }
      setCrest(nextCol, nextHeight, range);
      prevCol = nextCol;
      prevHeight = nextHeight;
    }
  }

  private function setCrest(col as Number, height as Float, range as Number) as Void {
    var clamped = height > 1.0 ? 1.0 : height;
    var y = HORIZON - Math.round(clamped * range).toNumber();
    if (y > BOTTOM + OUTLINE) {
      y = BOTTOM + OUTLINE;
    } else if (y < TOP) {
      y = TOP;
    }
    crests[col] = y;
    if (height >= 0.0) {
      hasDaylight = true;
    }
  }

  private function drawSun(dc as Dc, sun as SunModel, now as Number) as Void {
    sampleSun(sun, now);
    if (!hasDaylight) {
      return;
    }
    drawSunHatch(dc);
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    drawStroke(dc, OUTLINE);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    drawStroke(dc, 0);
  }

  private function drawSunHatch(dc as Dc) as Void {
    dc.setPenWidth(1);
    var maxYOff = BOTTOM - 1 - TOP;
    var maxDiag = WIDTH - 1 + maxYOff;
    for (var d = 0; d <= maxDiag; d += 3) {
      var cMin = d > maxYOff ? d - maxYOff : 0;
      var cMax = d < WIDTH - 1 ? d : WIDTH - 1;
      var runStart = -1;
      for (var col = cMin; col <= cMax; col++) {
        var y = TOP + d - col;
        var lit = y >= crests[col] + CORE_THICKNESS;
        if (lit) {
          if (runStart < 0) {
            runStart = col;
          }
        } else if (runStart >= 0) {
          drawHatchRun(dc, d, runStart, col - 1);
          runStart = -1;
        }
      }
      if (runStart >= 0) {
        drawHatchRun(dc, d, runStart, cMax);
      }
    }
  }

  private function drawHatchRun(dc as Dc, d as Number, c0 as Number, c1 as Number) as Void {
    if (c0 == c1) {
      dc.fillRectangle(LEFT + c0, TOP + d - c0, 1, 1);
    } else {
      dc.drawLine(LEFT + c0, TOP + d - c0, LEFT + c1, TOP + d - c1);
    }
  }

  private function drawStroke(dc as Dc, margin as Number) as Void {
    var col = 0;
    while (col < WIDTH) {
      var crest = crests[col];
      var top = crest - margin;
      if (top >= BOTTOM) {
        col++;
        continue;
      }
      var bottom = crest + CORE_THICKNESS + margin;
      if (top < TOP) {
        top = TOP;
      }
      if (bottom > BOTTOM) {
        bottom = BOTTOM;
      }
      var nextCol = col + 1;
      while (nextCol < WIDTH && crests[nextCol] == crest) {
        nextCol++;
      }
      dc.fillRectangle(LEFT + col, top, nextCol - col, bottom - top);
      col = nextCol;
    }
  }
}
