import Toybox.Graphics;
import Toybox.Lang;

module CloudGraph {
  const X as Number = 79;
  const Y as Number = 124;
  const HOUR_WIDTH as Number = 4;
  const BAND_HEIGHT as Number = 7;

  function draw(dc as Dc, forecast as CloudForecast?) as Void {
    if (forecast == null) {
      return;
    }

    var width = HOUR_WIDTH * CloudForecast.HOURS;
    var right = X + width + 1;
    var bottom = Y + BAND_HEIGHT * 3 + 3;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(X - 1, Y - 2, width + 2, 1);
    dc.fillRectangle(X - 2, Y - 1, 1, bottom - Y + 1);
    dc.fillRectangle(right, Y - 1, 1, bottom - Y + 1);
    dc.fillRectangle(X - 1, bottom, width + 2, 1);

    dc.drawText(X, Y - 22, Graphics.FONT_XTINY, forecast.firstLabel, Graphics.TEXT_JUSTIFY_LEFT);
    dc.drawText(X + width, Y - 22, Graphics.FONT_XTINY, forecast.lastLabel, Graphics.TEXT_JUSTIFY_RIGHT);

    for (var layer = 0; layer < 3; layer++) {
      drawBand(dc, forecast.samples, layer);
    }
  }

  function drawBand(dc as Dc, samples as Array<Number?>, layer as Number) as Void {
    var top = Y + layer * (BAND_HEIGHT + 1);
    var base = top + BAND_HEIGHT;
    var shift = (2 - layer) * 8;
    for (var hour = 0; hour < samples.size(); hour++) {
      var x = X + hour * HOUR_WIDTH;
      var packed = samples[hour];
      var coverage = packed == null ? CloudForecast.MISSING : (packed >> shift) & 255;
      if (coverage == CloudForecast.MISSING) {
        dc.fillRectangle(x + HOUR_WIDTH / 2, top + BAND_HEIGHT / 2, 1, 1);
      } else {
        var height = thickness(coverage);
        if (height > 0) {
          dc.fillRectangle(x, base - height, HOUR_WIDTH, height);
        }
      }
    }
  }

  function thickness(coverage as Number) as Number {
    return (coverage * BAND_HEIGHT + 50) / 100;
  }
}
