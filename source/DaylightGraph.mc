import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class DaylightGraph {
  const LEFT as Number = 3;
  const WIDTH as Number = 48;
  const TOP as Number = 103;
  const BAND_HEIGHT as Number = 10;
  const BOTTOM as Number = TOP + 3 * BAND_HEIGHT;
  const CORE_THICKNESS as Number = 2;
  const OUTLINE as Number = 2;
  const HORIZON as Number = BOTTOM - CORE_THICKNESS;
  const WINDOW_SECONDS as Number = 12 * 3600;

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
  }

  private function columnTime(now as Number, column as Number) as Number {
    return now + column * WINDOW_SECONDS / (WIDTH - 1);
  }

  private function drawForecast(dc as Dc, clouds as CloudForecast, now as Number) as Void {
    for (var col = 0; col < WIDTH; col++) {
      var timestamp = columnTime(now, col);
      var cloudTime = col == WIDTH - 1 ? timestamp - 1 : timestamp;
      drawClouds(dc, col, clouds.at(cloudTime));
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
    for (var col = 0; col < WIDTH; col++) {
      var height = sun.height(columnTime(now, col));
      crests[col] = HORIZON - Math.round((height > 1.0 ? 1.0 : height) * (HORIZON - TOP)).toNumber();
      if (height >= 0.0) {
        hasDaylight = true;
      }
    }
  }

  private function drawSun(dc as Dc, sun as SunModel, now as Number) as Void {
    sampleSun(sun, now);
    if (!hasDaylight) {
      return;
    }
    for (var col = 0; col < WIDTH; col++) {
      if (crests[col] < HORIZON) {
        drawSunFill(dc, col, crests[col] + CORE_THICKNESS);
      }
    }
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    drawStroke(dc, OUTLINE);
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    drawStroke(dc, 0);
  }

  private function drawStroke(dc as Dc, margin as Number) as Void {
    for (var col = 0; col < crests.size(); col++) {
      var top = crests[col] - margin;
      if (top >= BOTTOM) {
        continue;
      }

      var bottom = crests[col] + CORE_THICKNESS + margin;
      if (top < TOP) {
        top = TOP;
      }
      if (bottom > BOTTOM) {
        bottom = BOTTOM;
      }
      dc.fillRectangle(LEFT + col, top, 1, bottom - top);
    }
  }

  private function drawSunFill(dc as Dc, col as Number, top as Number) as Void {
    var phase = (col + top - TOP) % 3;
    for (var y = top + (3 - phase) % 3; y < BOTTOM; y += 3) {
      dc.fillRectangle(LEFT + col, y, 1, 1);
    }
  }

  private function drawClouds(dc as Dc, col as Number, layers as Number?) as Void {
    var x = LEFT + col;
    for (var layer = 0; layer < 3; layer++) {
      var center = TOP + layer * BAND_HEIGHT + BAND_HEIGHT / 2;
      var coverage = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
      if (coverage == CloudForecast.MISSING) {
        dc.fillRectangle(x, center + (col & 1), 1, 1);
      } else if (coverage > 0) {
        var rounded = (coverage * BAND_HEIGHT + 50) / 100;
        var thickness = rounded == 0 ? 1 : rounded;
        dc.fillRectangle(x, center - thickness / 2, 1, thickness);
      }
    }
  }
}
