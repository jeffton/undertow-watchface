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
    var hasWorkout = models.dayModel.hasWorkoutToday;
    var completed = 0;
    var filledDeg = 0;
    var prevDeg = 0;
    var todayDeg = 0;
    var progress = 0;
    var goal = active.goal;

    if (goal > 0) {
      completed = active.weekly / goal;
      progress = active.weekly % goal;
      if (completed > 0 && progress == 0) {
        progress = goal;
      }
      filledDeg = Utils.scaleValue(progress, goal, 360);
      if (filledDeg > 360) {
        filledDeg = 360;
      }
      var prevVal = progress > active.daily ? progress - active.daily : 0;
      prevDeg = Utils.scaleValue(prevVal, goal, 360);
      if (prevDeg > filledDeg) {
        prevDeg = filledDeg;
      }
      todayDeg = filledDeg - prevDeg;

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
        if (todayDeg > 0) {
          var startDeg = (90 - prevDeg + 720) % 360;
          if (hasWorkout) {
            drawArcSpan(dc, RING_R, dim ? 3 : 7, Tide.SAGE, startDeg, todayDeg);
            if (!dim) {
              drawArcSpan(dc, RING_R + 2, 2, Tide.SAGE_HI, startDeg, todayDeg);
              drawArcSpan(dc, RING_R, 2, Tide.SUN_HI, startDeg, todayDeg);
            } else {
              drawArcSpan(dc, RING_R, 1, Tide.SUN, startDeg, todayDeg);
            }
          } else {
            drawArcSpan(dc, RING_R, dim ? 3 : 7, Tide.SAGE, startDeg, todayDeg);
            if (!dim) {
              drawArcSpan(dc, RING_R + 2, 2, Tide.SAGE_HI, startDeg, todayDeg);
            }
          }
        }
      }

      drawWeekdayNotches(dc, dim);
      if (!dim && prevDeg >= 4 && todayDeg >= 4) {
        drawRadialTick(dc, prevDeg.toFloat(), RING_R - 5, RING_R + 5, Tide.INK, 2);
      }
    } else if (hasWorkout) {
      Tide.ink(dc, dim ? 0x262C33 : Tide.RIM, 1);
      dc.drawCircle(CX, CY, RING_R);
    }

    if (hasWorkout) {
      if (!dim && todayDeg >= 14) {
        drawRingMomentumCut(dc, (filledDeg - 8).toFloat());
        if (todayDeg >= 22) {
          drawRingMomentumCut(dc, (filledDeg - 14).toFloat());
        }
      }
      drawWorkoutClasp(dc, filledDeg.toFloat(), dim);
    }

    if (goal > 0 && completed == 0) {
      var weekday = models.dayModel.weekday;
      var ahead = progress * 7 >= weekday * goal;
      drawPacePointer(dc, weekday, ahead, dim);
    }

    drawCrownStars(dc, completed, icons, font);
  }

  function drawRecoveryDial(dc as Dc, hours as Number, icons as Icons, dim as Boolean) as Void {
    var cx = 195;
    var cy = 82;
    var days = (hours + 23) / 24;
    var deg = Utils.scaleValue(hours, days * 24, 360);
    if (deg > 360) {
      deg = 360;
    }
    var arcColor = hours > 48 ? Tide.AMBER : Tide.PEARL;
    var hiColor = hours > 48 ? Tide.SUN_HI : Tide.WHITE;

    if (dim) {
      Tide.ink(dc, Tide.RIM, 1);
      dc.drawCircle(cx, cy, 14);
      if (deg > 0) {
        drawArcAt(dc, cx, cy, 11, 2, arcColor, 90, deg);
      }
      if (days > 1) {
        drawRecoveryDividers(dc, cx, cy, days, 8.5, 13.0, Graphics.COLOR_BLACK, 3);
      }
      return;
    }

    dc.drawBitmap(cx - 16, cy - 16, icons.recovery.get(Rez.Drawables.RecoveryDial));
    var dialX = cx - 1;
    var dialY = cy - 1;
    if (deg > 0) {
      drawArcAt(dc, dialX, dialY, 10, 3, arcColor, 90, deg);
      drawArcAt(dc, dialX, dialY, 11, 1, hiColor, 90, deg);
    }
    if (days > 1) {
      drawRecoveryDividers(dc, dialX, dialY, days, 7.8, 12.2, Tide.INK, 2);
    }
  }

  function drawRecoveryDividers(
    dc as Dc,
    cx as Number,
    cy as Number,
    days as Number,
    r0 as Float,
    r1 as Float,
    color as Number,
    width as Number
  ) as Void {
    Tide.ink(dc, color, width);
    for (var i = 0; i < days; i++) {
      var rad = Math.toRadians((i * 360.0) / days.toFloat());
      var dx = Math.sin(rad);
      var dy = -Math.cos(rad);
      dc.drawLine(cx + r0 * dx, cy + r0 * dy, cx + r1 * dx, cy + r1 * dy);
    }
  }

  function drawArcAt(
    dc as Dc,
    cx as Number,
    cy as Number,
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
      dc.drawCircle(cx, cy, radius);
      return;
    }
    var endDeg = (startDeg - spanDeg + 720) % 360;
    if (endDeg == startDeg) {
      return;
    }
    dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, startDeg, endDeg);
  }

  function drawArcSpan(
    dc as Dc,
    radius as Number,
    width as Number,
    color as Number,
    startDeg as Number,
    spanDeg as Number
  ) as Void {
    drawArcAt(dc, CX, CY, radius, width, color, startDeg, spanDeg);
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

  function drawRingMomentumCut(dc as Dc, cwDeg as Float) as Void {
    var rad = Math.toRadians(cwDeg);
    var dx = Math.sin(rad);
    var dy = -Math.cos(rad);
    var tx = Math.cos(rad);
    var ty = Math.sin(rad);

    var rMid = RING_R.toFloat();
    var pLead = [CX + rMid * dx + 2.4 * tx, CY + rMid * dy + 2.4 * ty] as [Numeric, Numeric];
    var pOut = [CX + (rMid + 3.4) * dx - 1.6 * tx, CY + (rMid + 3.4) * dy - 1.6 * ty] as [Numeric, Numeric];
    var pIn = [CX + (rMid - 3.4) * dx - 1.6 * tx, CY + (rMid - 3.4) * dy - 1.6 * ty] as [Numeric, Numeric];

    Tide.ink(dc, Tide.INK, 2);
    dc.drawLine(pOut[0], pOut[1], pLead[0], pLead[1]);
    dc.drawLine(pLead[0], pLead[1], pIn[0], pIn[1]);
  }

  function drawWorkoutClasp(dc as Dc, cwDeg as Float, dim as Boolean) as Void {
    var rad = Math.toRadians(cwDeg);
    var dx = Math.sin(rad);
    var dy = -Math.cos(rad);
    var tx = Math.cos(rad);
    var ty = Math.sin(rad);

    var rMid = RING_R.toFloat();
    var rOut = 192.4;
    var rIn = 181.6;

    var lead = [CX + rMid * dx + 9.5 * tx, CY + rMid * dy + 9.5 * ty] as [Numeric, Numeric];
    var tail = [CX + rMid * dx - 7.0 * tx, CY + rMid * dy - 7.0 * ty] as [Numeric, Numeric];
    var outer = [CX + rOut * dx - 1.0 * tx, CY + rOut * dy - 1.0 * ty] as [Numeric, Numeric];
    var inner = [CX + rIn * dx - 1.0 * tx, CY + rIn * dy - 1.0 * ty] as [Numeric, Numeric];

    if (dim) {
      Tide.ink(dc, Tide.SUN_HI, 2);
      Tide.strokePolygon(dc, [lead, outer, tail, inner]);
      return;
    }

    Tide.ink(dc, Tide.SUN_HI, 1);
    dc.fillPolygon([lead, outer, tail]);
    Tide.ink(dc, Tide.SUN, 1);
    dc.fillPolygon([lead, tail, inner]);

    var pLead = [CX + rMid * dx + 4.2 * tx, CY + rMid * dy + 4.2 * ty] as [Numeric, Numeric];
    var pTail = [CX + rMid * dx - 2.8 * tx, CY + rMid * dy - 2.8 * ty] as [Numeric, Numeric];
    var pOut = [CX + (rMid + 2.2) * dx - 0.5 * tx, CY + (rMid + 2.2) * dy - 0.5 * ty] as [Numeric, Numeric];
    var pIn = [CX + (rMid - 2.2) * dx - 0.5 * tx, CY + (rMid - 2.2) * dy - 0.5 * ty] as [Numeric, Numeric];
    Tide.ink(dc, Tide.WHITE, 1);
    dc.fillPolygon([pLead, pOut, pTail, pIn]);

    Tide.ink(dc, Tide.INK, 2);
    Tide.strokePolygon(dc, [lead, outer, tail, inner]);
  }

  function drawPacePointer(dc as Dc, weekday as Number, ahead as Boolean, dim as Boolean) as Void {
    var cwDeg = (weekday * 360.0) / 7.0;
    var rad = Math.toRadians(cwDeg);
    var dx = Math.sin(rad);
    var dy = -Math.cos(rad);
    var tx = Math.cos(rad);
    var ty = Math.sin(rad);

    var rBack = 171.0;
    var rNotch = 174.8;
    var rMid = 180.5;
    var rTip = 191.6;
    var halfBack = 8.0;
    var halfMid = 7.4;

    var backL = [CX + rBack * dx - halfBack * tx, CY + rBack * dy - halfBack * ty] as [Numeric, Numeric];
    var backR = [CX + rBack * dx + halfBack * tx, CY + rBack * dy + halfBack * ty] as [Numeric, Numeric];
    var notch = [CX + rNotch * dx, CY + rNotch * dy] as [Numeric, Numeric];
    var midL = [CX + rMid * dx - halfMid * tx, CY + rMid * dy - halfMid * ty] as [Numeric, Numeric];
    var midR = [CX + rMid * dx + halfMid * tx, CY + rMid * dy + halfMid * ty] as [Numeric, Numeric];
    var tip = [CX + rTip * dx, CY + rTip * dy] as [Numeric, Numeric];

    var light = ahead ? 0xFFE98A : 0xD2DAE3;
    var dark = ahead ? 0xD98718 : 0x6D7784;
    var rim = ahead ? Tide.WHITE : 0xF0F4F8;

    if (dim) {
      Tide.ink(dc, light, 2);
      Tide.strokePolygon(dc, [backL, notch, backR, midR, tip, midL]);
      return;
    }

    var sx = 1.5;
    var sy = 1.8;
    Tide.ink(dc, 0x1A2027, 1);
    dc.fillPolygon([
      [backL[0] + sx, backL[1] + sy],
      [notch[0] + sx, notch[1] + sy],
      [backR[0] + sx, backR[1] + sy],
      [midR[0] + sx, midR[1] + sy],
      [midL[0] + sx, midL[1] + sy]
    ]);

    Tide.ink(dc, light, 1);
    dc.fillPolygon([backL, notch, tip, midL]);
    Tide.ink(dc, dark, 1);
    dc.fillPolygon([notch, backR, midR, tip]);

    Tide.ink(dc, rim, 1);
    dc.drawLine(backL[0] + 1.0 * tx, backL[1] + 1.0 * ty, midL[0] + 1.2 * tx, midL[1] + 1.2 * ty);
    dc.drawLine(midL[0] + 1.2 * tx, midL[1] + 1.2 * ty, tip[0], tip[1]);

    Tide.ink(dc, Tide.INK, 2);
    Tide.strokePolygon(dc, [backL, notch, backR, midR, tip, midL]);
  }

  function drawCrownStars(
    dc as Dc,
    completed as Number,
    icons as Icons,
    font as FontResource
  ) as Void {
    if (completed <= 0) {
      return;
    }
    var y = 19;
    var starIcon = icons.star.get(Rez.Drawables.StarGoal);
    if (completed >= 4) {
      var label = completed.toString() + "×";
      var labelW = dc.getTextWidthInPixels(label, font);
      var span = 15 + 2 + labelW;
      var start = CX - span / 2;
      dc.drawBitmap(start, y, starIcon);
      Tide.ink(dc, Tide.SUN_HI, 1);
      dc.drawText(start + 17, y + 7, font, label, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    } else {
      var starSpan = completed * 15;
      var starStart = CX - starSpan / 2;
      for (var i = 0; i < completed; i++) {
        dc.drawBitmap(starStart + i * 15, y, starIcon);
      }
    }
  }
}
