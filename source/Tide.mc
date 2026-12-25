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
  const PANEL as Number = 0x161B22;
  const DROP as Number = 0x2E3640;
  const TRACK as Number = 0x1D2228;
  const SEA as Number = 0x4EA6C7;
  const SEA_HI as Number = 0x8EDAF0;
  const SEA_SOFT as Number = 0x6F9FB2;
  const RAIN as Number = 0x3D95CE;
  const RAIN_HI as Number = 0x8CD9FA;
  const SAGE as Number = 0x5CB57E;
  const SAGE_HI as Number = 0x9DE8B9;
  const SAGE_DEEP as Number = 0x2B593E;
  const SAGE_DEEP_HI as Number = 0x42805B;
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

  function drawComicBox(
    dc as Dc,
    x as Number,
    y as Number,
    w as Number,
    h as Number,
    cut as Number,
    fill as Number,
    rimColor as Number,
    dropX as Number,
    dropY as Number
  ) as Void {
    if (cut <= 0) {
      ink(dc, DROP, 1);
      dc.fillRectangle(x + dropX, y + dropY, w, h);
      ink(dc, rimColor, 1);
      dc.fillRectangle(x - 1, y - 1, w + 2, h + 2);
      ink(dc, fill, 1);
      dc.fillRectangle(x, y, w, h);
      ink(dc, INK, 2);
      dc.drawRectangle(x, y, w, h);
      return;
    }
    ink(dc, DROP, 1);
    dc.fillPolygon(chamferPoints(x + dropX, y + dropY, w, h, cut));
    ink(dc, rimColor, 1);
    dc.fillPolygon(chamferPoints(x - 1, y - 1, w + 2, h + 2, cut));
    ink(dc, fill, 1);
    dc.fillPolygon(chamferPoints(x, y, w, h, cut));
    ink(dc, INK, 2);
    strokePolygon(dc, chamferPoints(x, y, w, h, cut));
  }

  function drawComicOutline(
    dc as Dc,
    x as Number,
    y as Number,
    w as Number,
    h as Number,
    cut as Number,
    color as Number,
    width as Number
  ) as Void {
    ink(dc, color, width);
    if (cut <= 0) {
      dc.drawRectangle(x, y, w, h);
      return;
    }
    strokePolygon(dc, chamferPoints(x, y, w, h, cut));
  }

  function pressureNeedle(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, 0xB8BFC7, 1);
    dc.fillPolygon([
      [x + 1 + 10.5 * dx, y + 1.5 + 10.5 * dy],
      [x + 1 - 5.5 * dx + 3.2 * dy, y + 1.5 - 5.5 * dy - 3.2 * dx],
      [x + 1 - 6.5 * dx, y + 1.5 - 6.5 * dy],
      [x + 1 - 5.5 * dx - 3.2 * dy, y + 1.5 - 5.5 * dy + 3.2 * dx]
    ]);
    ink(dc, INK, 1);
    dc.fillPolygon([
      [x + 11.0 * dx, y + 11.0 * dy],
      [x - 6.0 * dx + 3.4 * dy, y - 6.0 * dy - 3.4 * dx],
      [x - 7.2 * dx, y - 7.2 * dy],
      [x - 6.0 * dx - 3.4 * dy, y - 6.0 * dy + 3.4 * dx]
    ]);
    ink(dc, CRIMSON, 1);
    dc.fillPolygon([
      [x + 9.8 * dx, y + 9.8 * dy],
      [x + 3.0 * dx + 1.5 * dy, y + 3.0 * dy - 1.5 * dx],
      [x + 3.0 * dx - 1.5 * dy, y + 3.0 * dy + 1.5 * dx]
    ]);
    ink(dc, INK, 1);
    dc.fillCircle(x, y, 2.5);
    ink(dc, PAPER, 1);
    dc.fillCircle(x, y, 1);
  }

  function pressureOutline(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, SILVER, 1);
    dc.drawCircle(x, y, 15);
    dc.drawLine(x, y - 15, x, y - 12);
    ink(dc, PAPER, 2);
    dc.drawLine(x - 6.0 * dx, y - 6.0 * dy, x + 3.0 * dx, y + 3.0 * dy);
    ink(dc, CRIMSON, 2);
    dc.drawLine(x + 2.0 * dx, y + 2.0 * dy, x + 10.5 * dx, y + 10.5 * dy);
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
}
