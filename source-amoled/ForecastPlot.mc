import Toybox.Graphics;
import Toybox.Lang;

class ForecastPlot {
  private const WIDTH as Number = 300;
  private const HORIZON as Number = 52;
  private const LEFT as Number = 6;
  private const HOUR as Number = 24;
  private const SPAN as Number = 12 * HOUR;
  private const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private var image as BufferedBitmap;
  private var forecast as WeatherModel?;
  private var minute as Number?;

  function initialize() {
    image = Graphics.createBufferedBitmap({:width => WIDTH, :height => 60}).get() as BufferedBitmap;
  }

  function draw(dc as Dc, weather as WeatherModel, now as Number) as Void {
    if (weather.sun == null && weather.cloudForecast == null) {
      return;
    }
    if (forecast != weather || minute != now / 60) {
      render(image.getDc(), weather, now);
      minute = now / 60;
      forecast = weather;
    }
    dc.drawBitmap(45, 231, image);
  }

  private function render(dc as Dc, weather as WeatherModel, now as Number) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.TRACK, Graphics.COLOR_BLACK);
    dc.clear();
    dc.setPenWidth(2);
    dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    var hour = now - now % HOUR_SECONDS;
    var cloud = weather.cloudForecast;
    var offset = Utils.scaleValue(now - hour, HOUR_SECONDS, HOUR);
    for (var i = 0; i <= 12; i++) {
      var x = LEFT + i * HOUR - offset;
      if (x >= LEFT) {
        dc.setColor(Tide.SLATE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, HORIZON + 2, x, HORIZON + 5);
      }
      if (cloud != null) {
        drawHour(dc, x, cloud, hour + i * HOUR_SECONDS);
      }
    }
    var sun = weather.sun;
    if (sun != null) {
      drawSun(dc, sun, now);
    }
  }

  private function drawHour(dc as Dc, x as Number, cloud as CloudForecast, time as Number) as Void {
    var start = x < LEFT ? LEFT : x;
    var end = x + HOUR - 1;
    if (end > LEFT + SPAN) {
      end = LEFT + SPAN;
    }
    var layers = cloud.at(time);
    if (end > start) {
      for (var layer = 0; layer < 3; layer++) {
        var cover = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
        var y = 13 + layer * 15;
        if (cover == CloudForecast.MISSING) {
          dc.setColor(Tide.SLATE, Graphics.COLOR_TRANSPARENT);
          dc.fillCircle((start + end) / 2, y, 1);
        } else if (cover > 0) {
          var height = 1 + Utils.scaleValue(cover, 100, 12);
          dc.setColor(0x396484, Graphics.COLOR_TRANSPARENT);
          dc.fillRoundedRectangle(start, y - height / 2, end - start, height, 2);
        }
      }
    }
    var probability = cloud.probabilityAt(time);
    if (probability != null && probability > 0 && x >= LEFT && x < LEFT + SPAN) {
      var rain = Utils.scaleValue(probability, 100, 46);
      dc.setColor(Tide.SKY, Graphics.COLOR_TRANSPARENT);
      dc.fillRoundedRectangle(x - 2, HORIZON - rain, 5, rain, 2);
    }
  }

  private function drawSun(dc as Dc, sun as SunModel, now as Number) as Void {
    var y = heightAt(sun, now);
    var start = y;
    dc.setClip(0, 0, WIDTH, HORIZON + 1);
    dc.setPenWidth(3);
    dc.setColor(Tide.SUN, Graphics.COLOR_TRANSPARENT);
    for (var x = 8; x <= SPAN; x += 8) {
      var next = heightAt(sun, now + x * (HOUR_SECONDS / HOUR));
      if (y <= HORIZON || next <= HORIZON) {
        dc.drawLine(LEFT + x - 8, y, LEFT + x, next);
      }
      y = next;
    }
    dc.clearClip();
    if (start <= HORIZON) {
      dc.fillCircle(LEFT, start, 5);
    }
  }

  private function heightAt(sun as SunModel, time as Number) as Float {
    var elevation = sun.height(time);
    return HORIZON - 46.0 * (elevation > 1.0 ? 1.0 : elevation);
  }
}
