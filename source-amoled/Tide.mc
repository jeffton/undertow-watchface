import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module Tide {
  const WHITE as Number = 0xF7FAFF;
  const PEARL as Number = 0xE6F0FA;
  const SILVER as Number = 0xA8BED1;
  const AQUA as Number = 0x5CEAD6;
  const CYAN as Number = 0x2ED4FF;
  const OCEAN as Number = 0x38B6FF;
  const TEAL as Number = 0x2CD6C8;
  const COBALT as Number = 0x2D7FF9;
  const INDIGO as Number = 0x4A7BF7;
  const EMERALD as Number = 0x34DF80;
  const LAVENDER as Number = 0x9E84FF;
  const SUN as Number = 0xFFB838;
  const AMBER as Number = 0xFF9F33;
  const CORAL as Number = 0xFF425E;
  const SLATE as Number = 0x7A95AB;
  const TRACK as Number = 0x152536;
  const STEPS_TRACK as Number = 0x10291E;
  const ENERGY_TRACK as Number = 0x102838;
  const RECOVERY_TRACK as Number = 0x1D1833;

  function ink(dc as Dc, color as Number, width as Number) as Void {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(width);
  }

  function uvColor(uv as Number) as Number {
    if (uv <= 2) {
      return 0x38D486;
    }
    if (uv <= 5) {
      return 0xFFC236;
    }
    if (uv <= 7) {
      return 0xFF8236;
    }
    if (uv <= 10) {
      return 0xFF405A;
    }
    return 0xC84BFF;
  }

  function uvTextColor(uv as Number) as Number {
    return uv >= 8 ? WHITE : Graphics.COLOR_BLACK;
  }

  function energyColor(energy as Number?) as Number {
    if (energy == null) {
      return SLATE;
    }
    if (energy <= 15) {
      return CORAL;
    }
    if (energy <= 25) {
      return AMBER;
    }
    return CYAN;
  }

  function star(dc as Dc, x as Number, y as Number) as Void {
    dc.fillPolygon([[x, y - 5], [x + 2, y - 2], [x + 5, y - 2], [x + 3, y + 1],
                    [x + 3, y + 5], [x, y + 3], [x - 3, y + 5], [x - 3, y + 1],
                    [x - 5, y - 2], [x - 2, y - 2]]);
  }

  function pressureNeedle(dc as Dc, x as Number, y as Number, value as Float) as Void {
    var degrees = 3 * (value - 1013.25);
    var angle = Math.toRadians(degrees < -170 ? -170 : degrees > 170 ? 170 : degrees);
    var dx = Math.sin(angle);
    var dy = -Math.cos(angle);
    ink(dc, 0x0E1822, 1);
    dc.fillPolygon([
      [x + 16 * dx, y + 16 * dy],
      [x - 8 * dx + 4.5 * dy, y - 8 * dy - 4.5 * dx],
      [x - 10 * dx, y - 10 * dy],
      [x - 8 * dx - 4.5 * dy, y - 8 * dy + 4.5 * dx]
    ]);
    ink(dc, 0xD8EAF6, 1);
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
