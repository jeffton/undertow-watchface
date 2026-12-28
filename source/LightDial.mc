import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

class LightDial {
  private const MIDDLE as Number = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
  private const CLOCK_TOP as Number = 128;
  private const DIGIT_STEP as Number = 48;
  private const DIGIT_WIDTH as Number = 52;
  private const DIGIT_HEIGHT as Number = 84;
  private const COLON_GAP as Number = 8;
  private var title as FontResource = WatchUi.loadResource(Rez.Fonts.ComicTitle) as FontResource;
  private var active as IconSlot = new IconSlot();
  private var asleep as IconSlot = new IconSlot();

  function draw(dc as Dc, models as IModelsRepository, icons as Icons, event as Moment?, dim as Boolean) as Void {
    Tide.ink(dc, Tide.PAPER, 1);
    dc.drawText(195, 94, title, models.dayModel.date, MIDDLE);
    drawClock(dc, models.secondModel, dim);
    if (event != null) {
      var rise = models.sunTimes.isSunrise(event) == true;
      var sun = icons.sun.get(rise ? Rez.Drawables.LightSunRise : Rez.Drawables.LightSunSet);
      var time = Utils.formatTimeMoment(event);
      var x = (390 - 44 - dc.getTextWidthInPixels(time, title)) / 2;
      dc.drawBitmap(x, 278, sun);
      Tide.ink(dc, Tide.SUN, 1);
      dc.drawText(x + 44, 293, title, time, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
  }

  private function drawClock(dc as Dc, second as SecondModel, dim as Boolean) as Void {
    var digits = dim ? asleep.get(Rez.Drawables.LightDigitsAod) : active.get(Rez.Drawables.LightDigits);
    var time = second.clockTime;
    var center = colonX(second);
    var left = center - COLON_GAP - DIGIT_WIDTH;
    var right = center + COLON_GAP;
    if (time.hour >= 10) {
      drawDigit(dc, digits, left - DIGIT_STEP, time.hour / 10, 0);
    }
    drawDigit(dc, digits, left, time.hour % 10, 0);
    drawDigit(dc, digits, right, time.min / 10, DIGIT_HEIGHT);
    drawDigit(dc, digits, right + DIGIT_STEP, time.min % 10, DIGIT_HEIGHT);
    for (var i = -1; i <= 1; i += 2) {
      var y = CLOCK_TOP + 40 + i * 16;
      Tide.ink(dc, dim ? Tide.RIM : Tide.DROP, 1);
      dc.fillRectangle(center - 2, y - 2, 10, 10);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(center - 4, y - 4, 9, 9);
      Tide.ink(dc, Tide.WHITE, 1);
      dc.fillRectangle(center - 4, y - 4, 9, 2);
    }
  }

  private function colonX(second as SecondModel) as Number {
    return second.clockTime.hour < 10 ? 194 - DIGIT_STEP / 2 : 194;
  }

  function secondsX(second as SecondModel) as Number {
    return colonX(second) + COLON_GAP + DIGIT_STEP + DIGIT_WIDTH + 1;
  }

  private function drawDigit(dc as Dc, digits as BitmapResource, x as Number, digit as Number, row as Number) as Void {
    var column = digit * DIGIT_WIDTH;
    dc.drawBitmap2(x - column, CLOCK_TOP - row, digits, {
      :bitmapX => column, :bitmapY => row,
      :bitmapWidth => DIGIT_WIDTH, :bitmapHeight => DIGIT_HEIGHT
    });
  }
}
