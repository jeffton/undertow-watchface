import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

module Training {
  const CX as Number = 195;
  const CY as Number = 195;
  const RING_R as Number = 187;

  function drawRing(
    dc as Dc,
    models as IModelsRepository,
    icons as Icons,
    font as FontResource,
    dim as Boolean
  ) as Void {
    var active = models.minuteModel.activeMinutes;
    var completed = 0;
    if (active.goal > 0) {
      var goal = active.goal;
      completed = active.weekly / goal;
      var progress = active.weekly % goal;
      if (completed > 0 && progress == 0) {
        progress = goal;
      }
      var filledDeg = Utils.scaleValue(progress, goal, 360);
      if (filledDeg > 360) {
        filledDeg = 360;
      }
      var prevVal = progress > active.daily ? progress - active.daily : 0;
      var prevDeg = Utils.scaleValue(prevVal, goal, 360);
      if (prevDeg > filledDeg) {
        prevDeg = filledDeg;
      }

      if (!dim) {
        Tide.ink(dc, Tide.RIM, 1);
        dc.drawCircle(CX, CY, RING_R + 5);
        dc.drawCircle(CX, CY, RING_R - 5);
        Tide.ink(dc, Tide.TRACK, 9);
        dc.drawCircle(CX, CY, RING_R);
      } else {
        Tide.ink(dc, 0x262C33, 1);
        dc.drawCircle(CX, CY, RING_R);
      }

      if (filledDeg > 0) {
        if (prevDeg > 0) {
          drawArcSpan(dc, RING_R, dim ? 3 : 7, Tide.SAGE_DEEP, 90, prevDeg);
          if (!dim) {
            drawArcSpan(dc, RING_R + 2, 2, Tide.SAGE_DEEP_HI, 90, prevDeg);
          }
        }
        var todayDeg = filledDeg - prevDeg;
        if (todayDeg > 0) {
          var startDeg = (90 - prevDeg + 720) % 360;
          drawArcSpan(dc, RING_R, dim ? 3 : 7, Tide.SAGE, startDeg, todayDeg);
          if (!dim) {
            drawArcSpan(dc, RING_R + 2, 2, Tide.SAGE_HI, startDeg, todayDeg);
          }
        }
      }

      drawWeekdayNotches(dc, dim);
      if (!dim && prevDeg >= 4 && filledDeg - prevDeg >= 4) {
        drawRadialTick(dc, prevDeg.toFloat(), RING_R - 5, RING_R + 5, Tide.INK, 2);
      }

      if (completed == 0) {
        var weekday = models.dayModel.weekday;
        var ahead = progress * 7 >= weekday * goal;
        drawPacePointer(dc, weekday, ahead, dim);
      }
    }

    drawCrownBadges(dc, completed, models.dayModel.hasWorkoutToday, icons, font);
  }

  function drawRecovery(dc as Dc, hours as Number) as Void {
    var days = (hours + 23) / 24;
    var left = 130;
    var width = 130;
    var right = left + width;
    var filled = Utils.scaleValue(hours, days * 24, width);
    var top = 89;
    var height = 6;
    Tide.drawComicBox(dc, left, top, width, height, 0, Tide.TRACK, 0x3C444E, 1, 2);
    if (filled > 2) {
      var barW = filled - 2;
      if (barW > width - 2) {
        barW = width - 2;
      }
      var barX = right - 1 - barW;
      Tide.ink(dc, 0x8A939E, 1);
      dc.fillRectangle(barX, top + 1, barW, height - 2);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRectangle(barX, top + 1, barW, 2);
    }
    Tide.ink(dc, Tide.INK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * width / days - 2, top, 4, height);
    }
  }

  function drawArcSpan(
    dc as Dc,
    radius as Number,
    width as Number,
    color as Number,
    startDeg as Number,
    spanDeg as Number
  ) as Void {
    if (spanDeg <= 0) {
      return;
    }
    Tide.ink(dc, color, width);
    if (spanDeg >= 360) {
      dc.drawCircle(CX, CY, radius);
      return;
    }
    var endDeg = (startDeg - spanDeg + 720) % 360;
    if (endDeg == startDeg) {
      return;
    }
    dc.drawArc(CX, CY, radius, Graphics.ARC_CLOCKWISE, startDeg, endDeg);
  }

  function drawWeekdayNotches(dc as Dc, dim as Boolean) as Void {
    var inner = dim ? RING_R - 2 : RING_R - 5;
    var outer = dim ? RING_R + 2 : RING_R + 5;
    for (var i = 0; i < 7; i++) {
      var deg = (i * 360.0) / 7.0;
      drawRadialTick(dc, deg, inner, outer, Tide.INK, i == 0 ? 3 : 2);
    }
    if (!dim) {
      drawRadialTick(dc, 0.0, RING_R - 4, RING_R + 4, Tide.PAPER, 1);
    }
  }

  function drawRadialTick(
    dc as Dc,
    cwDeg as Float,
    r0 as Number,
    r1 as Number,
    color as Number,
    width as Number
  ) as Void {
    var rad = Math.toRadians(cwDeg);
    var dx = Math.sin(rad);
    var dy = -Math.cos(rad);
    Tide.ink(dc, color, width);
    dc.drawLine(CX + r0 * dx, CY + r0 * dy, CX + r1 * dx, CY + r1 * dy);
  }

  function drawPacePointer(dc as Dc, weekday as Number, ahead as Boolean, dim as Boolean) as Void {
    var cwDeg = (weekday * 360.0) / 7.0;
    var rad = Math.toRadians(cwDeg);
    var dx = Math.sin(rad);
    var dy = -Math.cos(rad);
    var tx = Math.cos(rad);
    var ty = Math.sin(rad);

    var rBase = 183.0;
    var rTip = 173.5;
    var halfW = 6.5;

    var tip = [CX + rTip * dx, CY + rTip * dy] as [Numeric, Numeric];
    var left = [CX + rBase * dx - halfW * tx, CY + rBase * dy - halfW * ty] as [Numeric, Numeric];
    var right = [CX + rBase * dx + halfW * tx, CY + rBase * dy + halfW * ty] as [Numeric, Numeric];
    var mid = [CX + rBase * dx, CY + rBase * dy] as [Numeric, Numeric];

    var light = ahead ? 0xFAD055 : 0xB4BDC7;
    var dark = ahead ? 0xC87C18 : 0x6A737E;
    if (dim) {
      Tide.ink(dc, light, 2);
      Tide.strokePolygon(dc, [left, right, tip]);
      return;
    }
    Tide.ink(dc, light, 1);
    dc.fillPolygon([left, mid, tip]);
    Tide.ink(dc, dark, 1);
    dc.fillPolygon([mid, right, tip]);
    Tide.ink(dc, Tide.INK, 2);
    Tide.strokePolygon(dc, [left, right, tip]);
  }

  function drawCrownBadges(
    dc as Dc,
    completed as Number,
    hasWorkoutToday as Boolean,
    icons as Icons,
    font as FontResource
  ) as Void {
    var y = 25;
    if (completed >= 4) {
      var starIcon = icons.star.get(Rez.Drawables.StarGoal);
      var label = completed.toString() + "×";
      var labelW = dc.getTextWidthInPixels(label, font);
      var span = 15 + 2 + labelW;
      var start = CX - span / 2;
      dc.drawBitmap(start, y, starIcon);
      Tide.ink(dc, Tide.SUN_HI, 1);
      dc.drawText(start + 17, y + 7, font, label, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
      if (hasWorkoutToday) {
        dc.drawBitmap(start - 33, y + 1, icons.wingLeft.get(Rez.Drawables.WingLeft));
        dc.drawBitmap(start + span + 3, y + 1, icons.wingRight.get(Rez.Drawables.WingRight));
      }
    } else if (completed > 0) {
      var starIcon = icons.star.get(Rez.Drawables.StarGoal);
      var starSpan = completed * 15;
      var starStart = CX - starSpan / 2;
      for (var i = 0; i < completed; i++) {
        dc.drawBitmap(starStart + i * 15, y, starIcon);
      }
      if (hasWorkoutToday) {
        dc.drawBitmap(starStart - 33, y + 1, icons.wingLeft.get(Rez.Drawables.WingLeft));
        dc.drawBitmap(starStart + starSpan + 3, y + 1, icons.wingRight.get(Rez.Drawables.WingRight));
      }
    } else if (hasWorkoutToday) {
      dc.drawBitmap(CX - 34, y + 1, icons.wingLeft.get(Rez.Drawables.WingLeft));
      dc.drawBitmap(CX + 4, y + 1, icons.wingRight.get(Rez.Drawables.WingRight));
      Tide.ink(dc, Tide.SAGE_HI, 1);
      dc.fillPolygon([[CX, y + 4], [CX + 3, y + 8], [CX, y + 12], [CX - 3, y + 8]]);
      Tide.ink(dc, Tide.INK, 1);
      Tide.strokePolygon(dc, [[CX, y + 4], [CX + 3, y + 8], [CX, y + 12], [CX - 3, y + 8]]);
    }
  }
}
