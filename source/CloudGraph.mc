import Toybox.Graphics;
import Toybox.Lang;

module CloudGraph {
  const X as Number = 81;
  const Y as Number = 120;
  const HOUR_WIDTH as Number = 3;
  const BAND_HEIGHT as Number = 7;
  const BAND_GAP as Number = 2;

  function draw(dc as Dc, forecast as CloudForecast?) as Void {
    if (forecast == null) {
      return;
    }

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

    for (var layer = 0; layer < 3; layer++) {
      drawBand(dc, forecast.samples, layer);
    }
  }

  function drawBand(dc as Dc, samples as Array<Number?>, layer as Number) as Void {
    var top = Y + layer * (BAND_HEIGHT + BAND_GAP);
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
