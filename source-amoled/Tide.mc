import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module Tide {
  const WHITE as Number = 0xF5FAFF;
  const FOAM as Number = 0x42E7CF;
  const SKY as Number = 0x55BFFF;
  const SUN as Number = 0xFFB550;
  const SLATE as Number = 0x7D9BB2;
  const TRACK as Number = 0x173344;

  function ink(dc as Dc, color as Number, width as Number) as Void {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(width);
  }

  function stressColor(stress as Numeric?) as Number {
    return stress == null || stress <= 25 ? FOAM : stress <= 50 ? 0xFF877E : stress <= 75 ? SUN : 0xFF394F;
  }

  function star(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([[x, y - 5], [x + 2, y - 2], [x + 5, y - 2], [x + 3, y + 1],
                    [x + 3, y + 5], [x, y + 3], [x - 3, y + 5], [x - 3, y + 1],
                    [x - 5, y - 2], [x - 2, y - 2]]);
  }

  function heart(dc as Dc, x as Number, y as Number, stress as Numeric?) as Void {
    ink(dc, stressColor(stress), 2);
    dc.fillCircle(x - 5, y - 3, 6);
    dc.fillCircle(x + 5, y - 3, 6);
    dc.fillPolygon([[x - 11, y - 2], [x, y + 10], [x + 11, y - 2]]);
  }

  function bolt(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([[x + 3, y - 12], [x - 8, y + 2], [x - 1, y + 2],
                    [x - 4, y + 12], [x + 8, y - 2], [x + 1, y - 2]]);
  }

  function shoe(dc as Dc, x as Number, y as Number) as Void {
    ink(dc, FOAM, 2);
    dc.drawLine(x - 11, y + 7, x + 11, y + 7);
    dc.drawLine(x - 11, y + 7, x - 11, y - 4);
    dc.drawLine(x - 11, y - 4, x - 6, y - 2);
    dc.drawLine(x - 6, y - 2, x - 2, y - 7);
    dc.drawLine(x - 2, y - 7, x + 4, y);
    dc.drawLine(x + 4, y, x + 11, y + 2);
    dc.drawLine(x + 11, y + 2, x + 11, y + 7);
    dc.drawLine(x - 10, y + 3, x + 10, y + 3);
  }

  function alarm(dc as Dc, x as Number, y as Number) as Void {
    ink(dc, SLATE, 2);
    dc.drawCircle(x, y, 9);
    dc.drawLine(x, y, x, y - 5);
    dc.drawLine(x, y, x + 4, y + 2);
    dc.drawLine(x - 10, y - 7, x - 6, y - 11);
    dc.drawLine(x + 10, y - 7, x + 6, y - 11);
  }

  function pressure(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, 0xA6CEE5, 2);
    dc.fillCircle(x, y, 18);
    ink(dc, Graphics.COLOR_BLACK, 2);
    for (var i = -4; i <= 4; i++) {
      var mark = Math.toRadians(i * 30);
      var sx = Math.sin(mark);
      var sy = -Math.cos(mark);
      var inner = i % 3 == 0 ? 13 : 15;
      dc.drawLine(x + inner * sx, y + inner * sy, x + 17 * sx, y + 17 * sy);
    }
    dc.fillPolygon([[x + 14 * dx, y + 14 * dy],
                    [x - 8 * dx + 4 * dy, y - 8 * dy - 4 * dx],
                    [x - 8 * dx - 4 * dy, y - 8 * dy + 4 * dx]]);
    ink(dc, WHITE, 1);
    dc.fillCircle(x, y, 1);
  }

  function sunEvent(dc as Dc, x as Number, y as Number, sunrise as Boolean) as Void {
    ink(dc, SUN, 2);
    dc.drawArc(x, y + 6, 8, Graphics.ARC_CLOCKWISE, 180, 0);
    dc.drawLine(x - 12, y + 6, x + 12, y + 6);
    dc.drawLine(x - 7, y + 10, x + 7, y + 10);
    var tip = sunrise ? y - 13 : y - 5;
    var base = y - 9;
    dc.drawLine(x, y - 13, x, y - 5);
    dc.drawLine(x - 4, base, x, tip);
    dc.drawLine(x + 4, base, x, tip);
  }

  function wave(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([
      [x - 12, y + 3], [x - 10, y + 2], [x - 8, y - 3],
      [x - 5, y - 7], [x - 2, y - 9], [x + 1, y - 10],
      [x + 4, y - 9], [x + 6, y - 6], [x + 3, y - 7],
      [x + 1, y - 6], [x - 1, y - 4], [x - 1, y],
      [x + 1, y + 3], [x + 4, y + 5], [x + 12, y + 5],
      [x + 12, y + 9], [x - 12, y + 9]
    ]);
  }

  function bearing(dc as Dc, x as Number, y as Number, direction as Numeric) as Void {
    var angle = Math.toRadians(direction);
    var dx = -Math.sin(angle);
    var dy = Math.cos(angle);
    dc.fillPolygon([[x + 12 * dx, y + 12 * dy],
                    [x - 9 * dx + 8 * dy, y - 9 * dy - 8 * dx],
                    [x - 5 * dx, y - 5 * dy],
                    [x - 9 * dx - 8 * dy, y - 9 * dy + 8 * dx]]);
  }

  function condition(dc as Dc, x as Number, y as Number, weather as String?) as Void {
    ink(dc, WHITE, 2);
    switch (weather == null ? "" : weather) {
      case "fog":
        dc.drawLine(x - 11, y - 6, x + 6, y - 6);
        dc.drawLine(x - 6, y, x + 11, y);
        dc.drawLine(x - 11, y + 6, x + 6, y + 6);
        break;
      case "snow":
      case "hail":
        for (var i = 0; i < 6; i++) {
          var angle = Math.toRadians(i * 60);
          var dx = Math.sin(angle);
          var dy = Math.cos(angle);
          dc.drawLine(x, y, x + 11 * dx, y + 11 * dy);
          dc.drawLine(x + 6 * dx, y + 6 * dy, x + 9 * dx - 3 * dy, y + 9 * dy + 3 * dx);
          dc.drawLine(x + 6 * dx, y + 6 * dy, x + 9 * dx + 3 * dy, y + 9 * dy - 3 * dx);
        }
        break;
      case "light rain":
      case "rain":
      case "heavy rain":
        dc.fillCircle(x - 6, y - 3, 5);
        dc.fillCircle(x + 1, y - 6, 7);
        dc.fillCircle(x + 7, y - 3, 5);
        ink(dc, SKY, 2);
        for (var j = -5; j <= 7; j += 6) {
          dc.drawLine(x + j, y + 5, x + j - 2, y + (weather.equals("heavy rain") ? 12 : 9));
        }
        break;
      case "thunder":
        ink(dc, SUN, 2);
        bolt(dc, x, y);
        break;
      default:
        dc.drawRoundedRectangle(x - 3, y - 11, 6, 17, 3);
        dc.fillCircle(x, y + 6, 6);
        dc.drawLine(x + 6, y - 8, x + 10, y - 8);
        dc.drawLine(x + 6, y - 3, x + 9, y - 3);
    }
  }
}
