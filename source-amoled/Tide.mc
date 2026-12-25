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
  const RIM as Number = 0x525B66;
  const PANEL as Number = 0x161A20;
  const DROP as Number = 0x2A313A;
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

  function drawCelPanel(
    dc as Dc,
    x as Number,
    y as Number,
    w as Number,
    h as Number,
    radius as Number,
    fill as Number,
    rimColor as Number,
    dropX as Number,
    dropY as Number
  ) as Void {
    ink(dc, DROP, 1);
    dc.fillRoundedRectangle(x + dropX, y + dropY, w, h, radius);
    ink(dc, rimColor, 1);
    dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, radius + 1);
    ink(dc, fill, 1);
    dc.fillRoundedRectangle(x, y, w, h, radius);
    ink(dc, INK, 2);
    dc.drawRoundedRectangle(x, y, w, h, radius);
  }

  function pressureNeedle(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, 0xB8BFC7, 1);
    dc.fillPolygon([
      [x + 1 + 13 * dx, y + 2 + 13 * dy],
      [x + 1 - 7 * dx + 3.8 * dy, y + 2 - 7 * dy - 3.8 * dx],
      [x + 1 - 8 * dx, y + 2 - 8 * dy],
      [x + 1 - 7 * dx - 3.8 * dy, y + 2 - 7 * dy + 3.8 * dx]
    ]);
    ink(dc, INK, 1);
    dc.fillPolygon([
      [x + 13.5 * dx, y + 13.5 * dy],
      [x - 7.5 * dx + 4.0 * dy, y - 7.5 * dy - 4.0 * dx],
      [x - 9.0 * dx, y - 9.0 * dy],
      [x - 7.5 * dx - 4.0 * dy, y - 7.5 * dy + 4.0 * dx]
    ]);
    ink(dc, CRIMSON, 1);
    dc.fillPolygon([
      [x + 12.2 * dx, y + 12.2 * dy],
      [x + 4.0 * dx + 1.8 * dy, y + 4.0 * dy - 1.8 * dx],
      [x + 4.0 * dx - 1.8 * dy, y + 4.0 * dy + 1.8 * dx]
    ]);
    ink(dc, INK, 1);
    dc.fillCircle(x, y, 3);
    ink(dc, PAPER, 1);
    dc.fillCircle(x, y, 1);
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
