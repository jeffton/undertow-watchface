import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module DaylightGraph {
  const LEFT as Number = 81;
  const RIGHT as Number = 113;
  const TOP as Number = 121;
  const BAND_HEIGHT as Number = 8;
  const BOTTOM as Number = TOP + 3 * BAND_HEIGHT;
  const CURVE_THICKNESS as Number = 2;
  const SOLAR_STEP as Number = 4;
  const SECONDS_PER_COLUMN as Number = 12 * 3600 / (RIGHT - LEFT);

  function draw(dc as Dc, weather as WeatherModel, now as Number) as Void {
    var sun = weather.sun;
    var clouds = weather.cloudForecast;
    if (sun == null && clouds == null) {
      return;
    }

    var nextHeight = sun == null ? 0.0 : sun.height(now);
    var height = nextHeight;
    var increment = 0.0;
    for (var col = 0; col <= RIGHT - LEFT; col++) {
      var x = LEFT + col;
      var timestamp = now + col * SECONDS_PER_COLUMN;
      if (sun != null && col % SOLAR_STEP == 0) {
        height = nextHeight;
        if (x != RIGHT) {
          nextHeight = sun.height(timestamp + SOLAR_STEP * SECONDS_PER_COLUMN);
          increment = (nextHeight - height) / SOLAR_STEP;
        }
      }

      var daylight = sun != null && height >= 0.0;
      var crest = BOTTOM - CURVE_THICKNESS;
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      if (daylight) {
        crest -= Math.round((height > 1.0 ? 1.0 : height) * (crest - TOP)).toNumber();
        drawSunFill(dc, x, crest + CURVE_THICKNESS);
      }

      if (clouds != null) {
        var cloudTime = x == RIGHT ? timestamp - 1 : timestamp;
        drawClouds(dc, x, clouds.at(cloudTime));
      }
      if (daylight) {
        dc.setColor(col % 2 == 0 ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, crest, 1, CURVE_THICKNESS);
      }
      height += increment;
    }

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
  }

  function drawSunFill(dc as Dc, x as Number, top as Number) as Void {
    var phase = (x - LEFT + top - TOP) % 3;
    for (var y = top + (3 - phase) % 3; y < BOTTOM; y += 3) {
      dc.fillRectangle(x, y, 1, 1);
    }
  }

  function drawClouds(dc as Dc, x as Number, layers as Number?) as Void {
    for (var layer = 0; layer < 3; layer++) {
      var center = TOP + layer * BAND_HEIGHT + BAND_HEIGHT / 2;
      var coverage = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
      if (coverage == CloudForecast.MISSING) {
        dc.fillRectangle(x, center + (x & 1), 1, 1);
      } else if (coverage > 0) {
        var rounded = (coverage * BAND_HEIGHT + 50) / 100;
        var thickness = rounded == 0 ? 1 : rounded;
        dc.fillRectangle(x, center - thickness / 2, 1, thickness);
      }
    }
  }
}
