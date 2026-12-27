import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module Tide {
  const INK as Number = 0x080A0E;
  const PAPER as Number = 0xF7F4EC;
  const WHITE as Number = 0xF3F5F7;
  const PEARL as Number = 0xDCE1E6;
  const SILVER as Number = 0xABB3BC;
  const MUTED as Number = 0x767E87;
  const RIM as Number = 0x5B6572;
  const DROP as Number = 0x2E3640;
  const TRACK as Number = 0x1D2228;
  const SEA as Number = 0x4EA6C7;
  const SEA_HI as Number = 0x8EDAF0;
  const RAIN as Number = 0x3D95CE;
  const RAIN_HI as Number = 0x8CD9FA;
  const CORAL as Number = 0xFF745E;
  const CORAL_HI as Number = 0xFFC8BA;
  const COPPER as Number = 0xA45424;
  const COPPER_HI as Number = 0xCE7840;
  const SUN as Number = 0xEDA62E;
  const SUN_HI as Number = 0xFFE88C;
  const AMBER as Number = 0xE58230;
  const CRIMSON as Number = 0xDC3C50;
  const PLUM as Number = 0xB23D6B;

  function ink(dc as Dc, color as Number, width as Number) as Void {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(width);
  }

  function uvColor(uv as Number) as Number {
    if (uv <= 2) {
      return 0x2F353C;
    }
    if (uv <= 5) {
      return SUN;
    }
    if (uv <= 7) {
      return AMBER;
    }
    if (uv <= 10) {
      return CRIMSON;
    }
    return PLUM;
  }

  function uvHighlight(uv as Number) as Number {
    if (uv <= 2) {
      return 0x505863;
    }
    if (uv <= 5) {
      return 0xFFDC78;
    }
    if (uv <= 7) {
      return 0xFFB870;
    }
    if (uv <= 10) {
      return 0xFF7D8E;
    }
    return 0xDB78A4;
  }

  function uvDimColor(uv as Number) as Number {
    return uv <= 2 ? SILVER : uvColor(uv);
  }

  function uvTextColor(uv as Number) as Number {
    if (uv <= 2) {
      return PAPER;
    }
    return uv >= 8 ? WHITE : INK;
  }

  function energyColor(energy as Number?) as Number {
    if (energy == null) {
      return MUTED;
    }
    if (energy <= 15) {
      return CRIMSON;
    }
    if (energy <= 25) {
      return AMBER;
    }
    return SEA;
  }

  function energyHighlight(energy as Number?) as Number {
    if (energy == null) {
      return SILVER;
    }
    if (energy <= 15) {
      return 0xFF8898;
    }
    if (energy <= 25) {
      return 0xFFCC78;
    }
    return SEA_HI;
  }

  function chamferPoints(x as Number, y as Number, w as Number, h as Number, cut as Number) as Array<[Numeric, Numeric]> {
    var r = x + w;
    var b = y + h;
    return [
      [x + cut, y],
      [r - cut, y],
      [r, y + cut],
      [r, b - cut],
      [r - cut, b],
      [x + cut, b],
      [x, b - cut],
      [x, y + cut]
    ];
  }

  function strokePolygon(dc as Dc, pts as Array<[Numeric, Numeric]>) as Void {
    var count = pts.size();
    for (var i = 0; i < count; i++) {
      var a = pts[i];
      var b = pts[(i + 1) % count];
      dc.drawLine(a[0], a[1], b[0], b[1]);
    }
  }

  function pressureNeedle(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, INK, 1);
    dc.fillPolygon([
      [x + 11.8 * dx, y + 11.8 * dy],
      [x + 3.6 * dy, y - 3.6 * dx],
      [x - 7.4 * dx, y - 7.4 * dy],
      [x - 3.6 * dy, y + 3.6 * dx]
    ]);
    ink(dc, CRIMSON, 1);
    dc.fillPolygon([
      [x + 11.0 * dx, y + 11.0 * dy],
      [x + 2.6 * dy, y - 2.6 * dx],
      [x + 1.0 * dx, y + 1.0 * dy],
      [x - 2.6 * dy, y + 2.6 * dx]
    ]);
    ink(dc, INK, 1);
    dc.fillCircle(x, y, 2.8);
    ink(dc, PAPER, 1);
    dc.fillCircle(x, y, 1.1);
  }

  function pressureOutline(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, SILVER, 1);
    dc.drawCircle(x, y, 15);
    dc.drawLine(x, y - 15, x, y - 11);
    ink(dc, PAPER, 2);
    dc.drawLine(x - 6.5 * dx, y - 6.5 * dy, x + 2.0 * dx, y + 2.0 * dy);
    ink(dc, CRIMSON, 2);
    dc.drawLine(x + 1.5 * dx, y + 1.5 * dy, x + 11.0 * dx, y + 11.0 * dy);
  }

  function windColor(speed as Numeric, bright as Boolean) as Number {
    var s = speed.toFloat();
    if (s < 4.0) {
      return bright ? 0x8C9EB2 : 0x5E7188;
    }
    if (s < 7.0) {
      return bright ? 0x60E4C4 : 0x3ABEA0;
    }
    if (s < 10.0) {
      return bright ? 0xA4E866 : 0x82CC48;
    }
    if (s < 13.0) {
      return bright ? 0xFFD260 : SUN;
    }
    if (s < 16.0) {
      return bright ? 0xFF6874 : CRIMSON;
    }
    return bright ? 0xF87CC6 : 0xE048A0;
  }

  function bearing(dc as Dc, x as Number, y as Number, direction as Numeric, fill as Number) as Void {
    var angle = Math.toRadians(direction);
    var dx = -Math.sin(angle);
    var dy = Math.cos(angle);
    ink(dc, INK, 1);
    dc.fillPolygon([[x + 11.5 * dx, y + 11.5 * dy],
                    [x - 8.5 * dx + 7.5 * dy, y - 8.5 * dy - 7.5 * dx],
                    [x - 4.0 * dx, y - 4.0 * dy],
                    [x - 8.5 * dx - 7.5 * dy, y - 8.5 * dy + 7.5 * dx]]);
    ink(dc, fill, 1);
    dc.fillPolygon([[x + 9.5 * dx, y + 9.5 * dy],
                    [x - 7.0 * dx + 5.8 * dy, y - 7.0 * dy - 5.8 * dx],
                    [x - 3.2 * dx, y - 3.2 * dy],
                    [x - 7.0 * dx - 5.8 * dy, y - 7.0 * dy + 5.8 * dx]]);
  }

  function windDart(dc as Dc, x as Number, y as Number, direction as Numeric, fill as Number, dim as Boolean) as Void {
    var angle = Math.toRadians(direction);
    var dx = -Math.sin(angle);
    var dy = Math.cos(angle);
    if (dim) {
      ink(dc, fill, 1);
      var tipX = x + 5.0 * dx;
      var tipY = y + 5.0 * dy;
      dc.drawLine(x - 4.0 * dx + 3.6 * dy, y - 4.0 * dy - 3.6 * dx, tipX, tipY);
      dc.drawLine(x - 4.0 * dx - 3.6 * dy, y - 4.0 * dy + 3.6 * dx, tipX, tipY);
      return;
    }
    ink(dc, INK, 1);
    dc.fillPolygon([[x + 6.4 * dx, y + 6.4 * dy],
                    [x - 4.8 * dx + 4.3 * dy, y - 4.8 * dy - 4.3 * dx],
                    [x - 2.1 * dx, y - 2.1 * dy],
                    [x - 4.8 * dx - 4.3 * dy, y - 4.8 * dy + 4.3 * dx]]);
    ink(dc, fill, 1);
    dc.fillPolygon([[x + 5.4 * dx, y + 5.4 * dy],
                    [x - 3.9 * dx + 3.5 * dy, y - 3.9 * dy - 3.5 * dx],
                    [x - 1.7 * dx, y - 1.7 * dy],
                    [x - 3.9 * dx - 3.5 * dy, y - 3.9 * dy + 3.5 * dx]]);
  }
}
