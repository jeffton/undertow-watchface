import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module DaylightGraph {
  const LEFT as Number = 112;
  const RIGHT as Number = 160;
  const CENTER_Y as Number = 133;
  const BAND_HEIGHT as Number = 10;
  const TOP as Number = CENTER_Y - 3 * BAND_HEIGHT / 2;
  const BOTTOM as Number = TOP + 3 * BAND_HEIGHT;
  const CORE_THICKNESS as Number = 2;
  const OUTLINE as Number = 2;
  const HORIZON as Number = BOTTOM - CORE_THICKNESS;
  const HORIZON_PIXEL as Float = 1.0 / (HORIZON - TOP);
  const SOLAR_STEP as Number = 4;
  const WINDOW_SECONDS as Number = 12 * 3600;

  function draw(dc as Dc, weather as WeatherModel, now as Number) as Void {
    var sun = weather.sun;
    var clouds = weather.cloudForecast;
    if (sun == null && clouds == null) {
      return;
    }

    var nextHeight = sun == null ? 0.0 : sun.height(now);
    var height = nextHeight;
    var increment = 0.0;
    var lastColumn = RIGHT - LEFT;
    var nextColumn = 0;
    var crests = new [lastColumn + 1]b;
    var hasDaylight = false;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    for (var col = 0; col <= lastColumn; col++) {
      var x = LEFT + col;
      var timestamp = now + col * WINDOW_SECONDS / lastColumn;
      if (sun != null && col == nextColumn) {
        height = nextHeight;
        if (col < lastColumn) {
          nextColumn = col + SOLAR_STEP;
          if (nextColumn > lastColumn) {
            nextColumn = lastColumn;
          }
          nextHeight = sun.height(now + nextColumn * WINDOW_SECONDS / lastColumn);
          increment = (nextHeight - height) / (nextColumn - col);
        }
      }

      var columnHeight = height;
      if (sun != null && col % SOLAR_STEP != 0 && col != lastColumn && height.abs() < HORIZON_PIXEL) {
        columnHeight = sun.height(timestamp);
      }
      if (sun != null) {
        var crest = HORIZON - Math.round((columnHeight > 1.0 ? 1.0 : columnHeight) * (HORIZON - TOP)).toNumber();
        crests[col] = crest;
        if (columnHeight >= 0.0) {
          hasDaylight = true;
          drawSunFill(dc, x, crest + CORE_THICKNESS);
        }
      }

      if (clouds != null) {
        var cloudTime = x == RIGHT ? timestamp - 1 : timestamp;
        drawClouds(dc, x, clouds.at(cloudTime));
      }
      height += increment;
    }

    if (hasDaylight) {
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      drawStroke(dc, crests, OUTLINE);
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      drawStroke(dc, crests, 0);
    }
  }

  function drawStroke(dc as Dc, crests as ByteArray, margin as Number) as Void {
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
