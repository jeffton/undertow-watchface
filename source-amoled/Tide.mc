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
  const DIM as Number = 0x89A5B6;
  const MIST as Number = 0x74C9BD;
  const DUSK as Number = 0xBF965E;

  function ink(dc as Dc, color as Number, width as Number) as Void {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(width);
  }

  function star(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([[x, y - 5], [x + 2, y - 2], [x + 5, y - 2], [x + 3, y + 1],
                    [x + 3, y + 5], [x, y + 3], [x - 3, y + 5], [x - 3, y + 1],
                    [x - 5, y - 2], [x - 2, y - 2]]);
  }

  function heart(dc as Dc, x as Number, y as Number, stress as Numeric?, dim as Boolean) as Void {
    var color = stress == null ? SLATE : stress <= 25 ? FOAM : stress <= 50 ? 0xFF8A7B : stress <= 75 ? SUN : 0xFF445B;
    ink(dc, dim ? DIM : color, 2);
    dc.fillCircle(x - 7, y - 4, 8);
    dc.fillCircle(x + 7, y - 4, 8);
    dc.fillPolygon([[x - 14, y], [x, y + 14], [x + 14, y]]);
    if (dim || stress == null) {
      return;
    }
    if (stress <= 25) {
      dc.drawArc(x, y, 21, Graphics.ARC_CLOCKWISE, 208, 152);
      dc.drawArc(x, y, 21, Graphics.ARC_CLOCKWISE, 28, -28);
    } else {
      bolt(dc, x - 24, y + 2);
      bolt(dc, x + 24, y + 2);
      if (stress > 50) {
        dc.drawLine(x - 30, y + 6, x - 34, y + 11);
        dc.drawLine(x + 30, y + 6, x + 34, y + 11);
      }
      if (stress > 75) {
        ink(dc, Graphics.COLOR_BLACK, 3);
        dc.drawLine(x + 2, y - 11, x - 3, y);
        dc.drawLine(x - 3, y, x + 3, y);
        dc.drawLine(x + 3, y, x - 2, y + 13);
      }
    }
  }

  function bolt(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([[x + 3, y - 12], [x - 8, y + 2], [x - 1, y + 2],
                    [x - 4, y + 12], [x + 8, y - 2], [x + 1, y - 2]]);
  }

  function alarm(dc as Dc, x as Number, y as Number) as Void {
    dc.fillCircle(x, y - 2, 8);
    dc.fillCircle(x, y - 10, 2);
    dc.fillPolygon([[x - 8, y - 2], [x - 11, y + 6], [x + 11, y + 6], [x + 8, y - 2]]);
    dc.fillCircle(x, y + 9, 2);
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
    var direction = sunrise ? -1 : 1;
    dc.fillPolygon([[x - 10, y - 6 * direction], [x + 10, y - 6 * direction], [x, y + 6 * direction]]);
    dc.fillRectangle(x - 10, y + 9 * direction - 1, 21, 2);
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

  function condition(dc as Dc, x as Number, y as Number, weather as String, dim as Boolean) as Void {
    switch (weather) {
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
        ink(dc, dim ? DIM : SKY, 2);
        for (var j = -5; j <= 7; j += 6) {
          dc.drawLine(x + j, y + 5, x + j - 2, y + (weather.equals("heavy rain") ? 12 : 9));
        }
        break;
      case "thunder":
        ink(dc, dim ? DUSK : SUN, 2);
        bolt(dc, x, y);
        break;
    }
  }
}
