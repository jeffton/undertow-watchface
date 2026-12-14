import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module DaylightGraph {
  const LEFT as Number = 58;
  const RIGHT as Number = 106;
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
      var crest = BOTTOM;
      if (sun != null && columnHeight >= 0.0) {
        crest = HORIZON - Math.round((columnHeight > 1.0 ? 1.0 : columnHeight) * (HORIZON - TOP)).toNumber();
        drawSunFill(dc, x, crest + CORE_THICKNESS);
      }
      crests[col] = crest;

      if (clouds != null) {
        var cloudTime = x == RIGHT ? timestamp - 1 : timestamp;
        drawClouds(dc, x, clouds.at(cloudTime));
      }
      height += increment;
    }

    if (sun != null) {
      drawSunCurve(dc, crests);
    }
  }

  function drawSunCurve(dc as Dc, crests as ByteArray) as Void {
    var lastColumn = RIGHT - LEFT;
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    for (var col = 0; col <= lastColumn; col++) {
      var crest = crests[col];
      if (crest == BOTTOM) {
        continue;
      }

      var top = crest - OUTLINE;
      var bottom = crest + CORE_THICKNESS + OUTLINE;
      if (top < TOP) {
        top = TOP;
      }
      if (bottom > BOTTOM) {
        bottom = BOTTOM;
      }
      dc.fillRectangle(LEFT + col, top, 1, bottom - top);

      if (joinsHorizon(crests, col)) {
        drawHorizonCap(dc, LEFT + col, crest);
      }
    }

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    for (var col = 0; col <= lastColumn; col++) {
      var crest = crests[col];
      if (crest < BOTTOM) {
        var thickness = joinsHorizon(crests, col) ? BOTTOM - crest : CORE_THICKNESS;
        dc.fillRectangle(LEFT + col, crest, 1, thickness);
      }
    }
  }

  function joinsHorizon(crests as ByteArray, col as Number) as Boolean {
    return (col > 0 && crests[col - 1] == BOTTOM)
      || (col < RIGHT - LEFT && crests[col + 1] == BOTTOM);
  }

  function drawHorizonCap(dc as Dc, x as Number, crest as Number) as Void {
    for (var offset = 1; offset <= OUTLINE; offset++) {
      var left = x - offset;
      var right = x + offset;
      var top = crest - OUTLINE + offset;
      if (left < LEFT) {
        left = LEFT;
      }
      if (right > RIGHT) {
        right = RIGHT;
      }
      dc.fillRectangle(left, top, right - left + 1, BOTTOM - top);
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
