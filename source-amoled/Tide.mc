import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module Tide {
  const WHITE as Number = 0xF3F5F7;
  const PEARL as Number = 0xDCE1E6;
  const SILVER as Number = 0xA8B0B8;
  const MUTED as Number = 0x767E87;
  const TRACK as Number = 0x1E2226;
  const SEA as Number = 0x52A8C7;
  const SEA_SOFT as Number = 0x6F9FB2;
  const RAIN as Number = 0x4698CF;
  const SAGE as Number = 0x60B580;
  const SAGE_GLOW as Number = 0x8AD9A5;
  const SAGE_DEEP as Number = 0x2F5940;
  const SUN as Number = 0xEBA83B;
  const AMBER as Number = 0xE38334;
  const CRIMSON as Number = 0xD94352;
  const PLUM as Number = 0xB23D6B;

  function ink(dc as Dc, color as Number, width as Number) as Void {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(width);
  }

  function uvColor(uv as Number) as Number {
    if (uv <= 2) {
      return 0x2E3338;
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

  function uvDimColor(uv as Number) as Number {
    return uv <= 2 ? SILVER : uvColor(uv);
  }

  function uvTextColor(uv as Number) as Number {
    if (uv <= 2) {
      return PEARL;
    }
    return uv >= 8 ? WHITE : Graphics.COLOR_BLACK;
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

  function pressureNeedle(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, 0x0F1216, 1);
    dc.fillPolygon([
      [x + 16 * dx, y + 16 * dy],
      [x - 8 * dx + 4.5 * dy, y - 8 * dy - 4.5 * dx],
      [x - 10 * dx, y - 10 * dy],
      [x - 8 * dx - 4.5 * dy, y - 8 * dy + 4.5 * dx]
    ]);
    ink(dc, 0xDCE1E6, 1);
    dc.fillCircle(x, y, 2);
  }

  function bearing(dc as Dc, x as Number, y as Number, direction as Numeric) as Void {
    var angle = Math.toRadians(direction);
    var dx = -Math.sin(angle);
    var dy = Math.cos(angle);
    dc.fillPolygon([[x + 10 * dx, y + 10 * dy],
                    [x - 7.5 * dx + 6.5 * dy, y - 7.5 * dy - 6.5 * dx],
                    [x - 3.5 * dx, y - 3.5 * dy],
                    [x - 7.5 * dx - 6.5 * dy, y - 7.5 * dy + 6.5 * dx]]);
  }
}
