import Toybox.Graphics;
import Toybox.Lang;

class ForecastPlot {
  private const HORIZON as Number = 52;
  private const LEFT as Number = 4;
  private const HOUR as Number = 22;
  private const SPAN as Number = 12 * HOUR;
  private const HOUR_SECONDS as Number = CloudForecast.SECONDS_PER_HOUR;
  private const STEP as Number = 6;
  private var image as BufferedBitmap;
  private var forecast as WeatherModel?;
  private var minute as Number?;
  private var sleeping as Boolean = false;

  function initialize() {
    image = Graphics.createBufferedBitmap({:width => SPAN + 8, :height => 60}).get() as BufferedBitmap;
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
    dc.drawBitmap(25, 222, image);
  }

  private function render(dc as Dc, weather as WeatherModel, now as Number) as Void {
    dc.setAntiAlias(true);
    dc.setColor(Tide.TRACK, Graphics.COLOR_BLACK);
    dc.clear();
    var hour = now - now % HOUR_SECONDS;
    var cloud = weather.cloudForecast;
    var offset = Utils.scaleValue(now - hour, HOUR_SECONDS, HOUR);
    if (!sleeping && cloud != null) {
      for (var i = 0; i <= 12; i++) {
        drawClouds(dc, LEFT + i * HOUR - offset, cloud.at(hour + i * HOUR_SECONDS));
      }
    }
    var sun = weather.sun;
    if (sun != null) {
      drawSun(dc, sun, now);
    }
    Tide.ink(dc, Tide.TRACK, 2);
    dc.drawLine(LEFT, HORIZON, LEFT + SPAN, HORIZON);
    for (var j = 0; j <= 12; j++) {
      var x = LEFT + j * HOUR - offset;
      if (x >= LEFT && x < LEFT + SPAN) {
        Tide.ink(dc, sleeping ? Tide.DIM : Tide.SLATE, 2);
        dc.drawLine(x, HORIZON + 2, x, HORIZON + 5);
        var probability = cloud == null ? null : cloud.probabilityAt(hour + j * HOUR_SECONDS);
        if (probability != null && probability > 0) {
          var rain = Utils.scaleValue(probability, 100, 46);
          Tide.ink(dc, sleeping ? Tide.DIM : Tide.SKY, 1);
          var thickness = sleeping ? 2 : 5;
          dc.fillRectangle(x - thickness / 2, HORIZON - rain, thickness, rain);
        }
      }
    }
  }

  private function drawClouds(dc as Dc, x as Number, layers as Number?) as Void {
    if (x >= LEFT + SPAN || x + HOUR <= LEFT) {
      return;
    }
    var start = x < LEFT ? LEFT : x;
    var end = x + HOUR;
    if (end > LEFT + SPAN) {
      end = LEFT + SPAN;
    }
    for (var layer = 0; layer < 3; layer++) {
      var cover = layers == null ? CloudForecast.MISSING : (layers >> (16 - 8 * layer)) & 255;
      var y = 12 + layer * 16;
      if (cover == CloudForecast.MISSING) {
        Tide.ink(dc, Tide.SLATE, 1);
        for (var i = start; i < end; i += 4) {
          dc.fillRectangle(i, y, 2, 2);
        }
      } else if (cover > 0) {
        var height = 1 + Utils.scaleValue(cover, 100, 15);
        Tide.ink(dc, 0x3D6681, 1);
        dc.fillRectangle(start, y - height / 2, end - start, height);
      }
    }
  }

  private function drawSun(dc as Dc, sun as SunModel, now as Number) as Void {
    var y = heightAt(sun, now);
    dc.setClip(LEFT, 0, SPAN, HORIZON);
    for (var x = STEP; x <= SPAN; x += STEP) {
      var next = heightAt(sun, now + x * HOUR_SECONDS / HOUR);
      if (y <= HORIZON || next <= HORIZON) {
        if (!sleeping && next < HORIZON) {
          Tide.ink(dc, 0x88673C, 1);
          dc.drawLine(LEFT + x, next, LEFT + x - (HORIZON - next), HORIZON);
        }
        Tide.ink(dc, sleeping ? Tide.DUSK : Tide.SUN, sleeping ? 2 : 4);
        dc.drawLine(LEFT + x - STEP, y, LEFT + x, next);
      }
      y = next;
    }
    if (!sleeping) {
      Tide.ink(dc, 0x88673C, 1);
      for (var edge = y + STEP; edge < HORIZON; edge += STEP) {
        dc.drawLine(LEFT + SPAN, edge, LEFT + SPAN - (HORIZON - edge), HORIZON);
      }
    }
    dc.clearClip();
  }

  private function heightAt(sun as SunModel, time as Number) as Float {
    var elevation = sun.height(time);
    return HORIZON - 46.0 * (elevation > 1.0 ? 1.0 : elevation);
  }
}
