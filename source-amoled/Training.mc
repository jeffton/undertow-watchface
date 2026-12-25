import Toybox.Graphics;
import Toybox.Lang;

module Training {
  const LEFT as Number = 119;
  const WIDTH as Number = 152;
  const TOP as Number = 334;
  const HEIGHT as Number = 15;

  function draw(dc as Dc, models as IModelsRepository, icons as Icons, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var active = minute.activeMinutes;
    if (active.goal > 0) {
      drawMinutes(dc, active, models.dayModel.weekday, icons, dim);
    }
    if (models.dayModel.hasWorkoutToday) {
      dc.drawBitmap(LEFT - 37, TOP - 2, icons.wingLeft.get(Rez.Drawables.WingLeft));
      dc.drawBitmap(LEFT + WIDTH + 3, TOP - 2, icons.wingRight.get(Rez.Drawables.WingRight));
    }
    if (!dim && minute.recoveryTime > 0) {
      drawRecovery(dc, minute.recoveryTime);
    }
  }

  function drawMinutes(
    dc as Dc,
    minutes as DailyWeekly,
    weekday as Number,
    icons as Icons,
    dim as Boolean
  ) as Void {
    var goal = minutes.goal;
    var completed = minutes.weekly / goal;
    var progress = minutes.weekly % goal;
    if (completed > 0 && progress == 0) {
      progress = goal;
    }
    var filled = Utils.scaleValue(progress, goal, WIDTH);
    var previous = progress > minutes.daily ? Utils.scaleValue(progress - minutes.daily, goal, WIDTH) : 0;
    var inset = dim ? 4 : 0;
    var top = TOP + inset;
    var height = HEIGHT - inset * 2;
    var radius = height / 2;

    if (!dim) {
      Tide.drawCelPanel(dc, LEFT, top, WIDTH, height, radius, Tide.TRACK, Tide.RIM, 2, 2);
    } else {
      Tide.ink(dc, Tide.RIM, 1);
      dc.drawRoundedRectangle(LEFT, top, WIDTH, height, radius);
    }
    var pad = dim ? 1 : 2;
    if (filled > pad) {
      var inH = height - pad * 2;
      var inR = inH / 2;
      dc.setClip(LEFT + pad, top + pad, filled - pad, inH);
      Tide.ink(dc, Tide.SAGE, 1);
      dc.fillRoundedRectangle(LEFT + pad, top + pad, WIDTH - pad * 2, inH, inR);
      var todayStart = previous > pad ? previous : pad;
      if (!dim && filled > todayStart) {
        dc.setClip(LEFT + todayStart, top + pad, filled - todayStart, 3);
        Tide.ink(dc, Tide.SAGE_HI, 1);
        dc.fillRoundedRectangle(LEFT + pad, top + pad, WIDTH - pad * 2, inH, inR);
      }
      if (previous > pad) {
        dc.setClip(LEFT + pad, top + pad, previous - pad, inH);
        Tide.ink(dc, Tide.SAGE_DEEP, 1);
        dc.fillRoundedRectangle(LEFT + pad, top + pad, WIDTH - pad * 2, inH, inR);
        if (!dim) {
          dc.setClip(LEFT + pad, top + pad, previous - pad, 3);
          Tide.ink(dc, Tide.SAGE_DEEP_HI, 1);
          dc.fillRoundedRectangle(LEFT + pad, top + pad, WIDTH - pad * 2, inH, inR);
        }
      }
      dc.clearClip();
      if (!dim && previous > 3 && filled - previous > 3) {
        Tide.ink(dc, Tide.INK, 2);
        dc.drawLine(LEFT + previous, top + 1, LEFT + previous, top + height - 1);
      }
    }

    if (completed == 0) {
      var marker = LEFT + Utils.scaleValue(weekday, 7, WIDTH);
      var ahead = progress * 7 >= weekday * goal;
      dc.drawBitmap(marker - 9, TOP - 15, icons.pace.get(ahead ? Rez.Drawables.PaceAhead : Rez.Drawables.PaceBehind));
    } else {
      var starIcon = icons.star.get(Rez.Drawables.StarGoal);
      for (var j = 0; j < completed && j * 16 + 16 <= WIDTH; j++) {
        dc.drawBitmap(LEFT + j * 16, TOP - 16, starIcon);
      }
    }
  }

  function drawRecovery(dc as Dc, hours as Number) as Void {
    var days = (hours + 23) / 24;
    var right = LEFT + WIDTH;
    var filled = Utils.scaleValue(hours, days * 24, WIDTH);
    var top = 356;
    var height = 7;
    Tide.drawCelPanel(dc, LEFT, top, WIDTH, height, 3, Tide.TRACK, 0x3C444E, 1, 2);
    if (filled > 2) {
      dc.setClip(right - filled + 1, top + 1, filled - 2, height - 2);
      Tide.ink(dc, 0x8A939E, 1);
      dc.fillRoundedRectangle(LEFT + 1, top + 1, WIDTH - 2, height - 2, 2);
      dc.setClip(right - filled + 1, top + 1, filled - 2, 2);
      Tide.ink(dc, Tide.PEARL, 1);
      dc.fillRoundedRectangle(LEFT + 1, top + 1, WIDTH - 2, height - 2, 2);
      dc.clearClip();
    }
    Tide.ink(dc, Tide.INK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * WIDTH / days - 2, top, 4, height);
    }
  }
}
