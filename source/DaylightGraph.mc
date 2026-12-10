import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module DaylightGraph {
  const LEFT as Number = 14;
  const RIGHT as Number = 110;
  const HORIZON as Number = 144;
  const HEIGHT as Number = 28;
  const SECONDS_PER_COLUMN as Number = 12 * 3600 / (RIGHT - LEFT);
  const SOLAR_STEP as Number = 4;
  const CLOUD_HEIGHT as Number = 7;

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

      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      var crest = HORIZON;
      if (height > 0) {
        crest -= Math.round((height > 1.0 ? 1.0 : height) * HEIGHT).toNumber();
        drawSunFill(dc, x, col, crest);
      }
      var hasCrest = crest < HORIZON && col % 3 < 2;
      if (hasCrest) {
        dc.fillRectangle(x, crest, 1, 1);
      }
      if (x != RIGHT) {
        drawClouds(dc, x, col, timestamp, clouds == null ? null : clouds.at(timestamp), hasCrest ? crest : HORIZON);
      }
      if (col % 4 == 0) {
        dc.fillRectangle(x, HORIZON, 1, 1);
      }
      height += increment;
    }
  }

  function drawSunFill(dc as Dc, x as Number, col as Number, crest as Number) as Void {
    if (col % 2 == 0) {
      var y = crest + 1;
      y += (col % 4 + 4 - y % 4) % 4;
      for (; y < HORIZON; y += 4) {
        dc.fillRectangle(x, y, 1, 1);
      }
    }
  }

  function drawClouds(dc as Dc, x as Number, col as Number, timestamp as Number, layers as Number?, crest as Number) as Void {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var second = timestamp % hour;
    var gutter = col != 0 && second >= hour - SECONDS_PER_COLUMN;
    for (var layer = 0; layer < 3; layer++) {
      var center = HORIZON - 23 + 9 * layer;
      var coverage = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
      if (coverage == CloudForecast.MISSING) {
        if (col % 4 == 1 || col == 0 || second < SECONDS_PER_COLUMN) {
          dc.fillRectangle(x, center, 1, 1);
        }
      } else if (coverage > 0 && !gutter) {
        var rounded = (coverage * CLOUD_HEIGHT + 50) / 100;
        var thickness = rounded == 0 ? 1 : rounded;
        drawCloudStroke(dc, x, center - thickness / 2, thickness, crest);
      }
    }
  }

  function drawCloudStroke(dc as Dc, x as Number, top as Number, thickness as Number, crest as Number) as Void {
    var bottom = top + thickness - 1;
    dc.fillRectangle(x, top, 1, thickness);
    if (thickness >= 4 && crest >= top && crest <= bottom) {
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      if (crest > top) {
        dc.fillRectangle(x, crest - 1, 1, 1);
      }
      if (crest < bottom) {
        dc.fillRectangle(x, crest + 1, 1, 1);
      }
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }
  }
}
