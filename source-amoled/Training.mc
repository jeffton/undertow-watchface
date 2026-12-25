import Toybox.Graphics;
import Toybox.Lang;

module Training {
  const LEFT as Number = 117;
  const WIDTH as Number = 156;
  const TOP as Number = 335;
  const HEIGHT as Number = 14;

  function draw(dc as Dc, models as IModelsRepository, icons as Icons, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var active = minute.activeMinutes;
    if (active.goal > 0) {
      drawMinutes(dc, active, models.dayModel.weekday, icons, dim);
    }
    if (models.dayModel.hasWorkoutToday) {
      dc.drawBitmap(LEFT - 34, TOP - 1, icons.wingLeft.get(Rez.Drawables.WingLeft));
      dc.drawBitmap(LEFT + WIDTH + 4, TOP - 1, icons.wingRight.get(Rez.Drawables.WingRight));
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
      Tide.ink(dc, Tide.TRACK, 1);
      dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
    }
    if (filled > 0) {
      dc.setClip(LEFT, top, filled, height);
      Tide.ink(dc, Tide.SAGE, 1);
      dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
      if (!dim && filled > previous) {
        dc.setClip(LEFT + previous, top, filled - previous, 3);
        Tide.ink(dc, Tide.SAGE_GLOW, 1);
        dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
      }
      if (previous > 0) {
        dc.setClip(LEFT, top, previous, height);
        Tide.ink(dc, Tide.SAGE_DEEP, 1);
        dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
      }
      dc.clearClip();
      if (!dim && previous > 2 && filled - previous > 2) {
        Tide.ink(dc, Graphics.COLOR_BLACK, 1);
        dc.fillRectangle(LEFT + previous, top, 1, height);
      }
    }

    if (completed == 0) {
      var marker = LEFT + Utils.scaleValue(weekday, 7, WIDTH);
      var ahead = progress * 7 >= weekday * goal;
      dc.drawBitmap(marker - 7, TOP - 12, icons.pace.get(ahead ? Rez.Drawables.PaceAhead : Rez.Drawables.PaceBehind));
    } else {
      var starIcon = icons.star.get(Rez.Drawables.StarGoal);
      for (var j = 0; j < completed && j * 15 + 14 <= WIDTH; j++) {
        dc.drawBitmap(LEFT + j * 15, TOP - 15, starIcon);
      }
    }
  }

  function drawRecovery(dc as Dc, hours as Number) as Void {
    var days = (hours + 23) / 24;
    var right = LEFT + WIDTH;
    var filled = Utils.scaleValue(hours, days * 24, WIDTH);
    var top = 356;
    var height = 6;
    Tide.ink(dc, Tide.TRACK, 1);
    dc.fillRoundedRectangle(LEFT, top, WIDTH, height, 3);
    if (filled > 0) {
      dc.setClip(right - filled, top, filled, height);
      Tide.ink(dc, 0x8A939E, 1);
      dc.fillRoundedRectangle(LEFT, top, WIDTH, height, 3);
      dc.clearClip();
    }
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * WIDTH / days - 2, top, 4, height);
    }
  }
}
