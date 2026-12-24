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
      drawMinutes(dc, active, models.dayModel.weekday, dim);
    }
    if (models.dayModel.hasWorkoutToday) {
      dc.drawBitmap(LEFT - 29, TOP, icons.wingLeft.get(Rez.Drawables.WingLeft));
      dc.drawBitmap(LEFT + WIDTH + 5, TOP, icons.wingRight.get(Rez.Drawables.WingRight));
    }
    if (!dim && minute.recoveryTime > 0) {
      drawRecovery(dc, minute.recoveryTime);
    }
  }

  function drawMinutes(dc as Dc, minutes as DailyWeekly, weekday as Number, dim as Boolean) as Void {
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
      Tide.ink(dc, Tide.EMERALD, 1);
      dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
      if (previous > 0) {
        dc.setClip(LEFT, top, previous, height);
        Tide.ink(dc, Tide.INDIGO, 1);
        dc.fillRoundedRectangle(LEFT, top, WIDTH, height, radius);
      }
      dc.clearClip();
    }

    Tide.ink(dc, Tide.SUN, 1);
    if (completed == 0) {
      var marker = LEFT + Utils.scaleValue(weekday, 7, WIDTH);
      dc.fillPolygon([[marker - 7, TOP - 12], [marker + 7, TOP - 12], [marker, TOP - 3]]);
      if (progress * 7 < weekday * goal) {
        Tide.ink(dc, Graphics.COLOR_BLACK, 1);
        dc.fillPolygon([[marker - 3, TOP - 10], [marker + 3, TOP - 10], [marker, TOP - 6]]);
      }
    } else {
      for (var j = 0; j < completed && j * 14 + 10 <= WIDTH; j++) {
        Tide.star(dc, LEFT + 5 + j * 14, TOP - 8);
      }
    }
  }

  function drawRecovery(dc as Dc, hours as Number) as Void {
    var days = (hours + 23) / 24;
    var right = LEFT + WIDTH;
    var filled = Utils.scaleValue(hours, days * 24, WIDTH);
    var top = 356;
    var height = 6;
    Tide.ink(dc, Tide.RECOVERY_TRACK, 1);
    dc.fillRoundedRectangle(LEFT, top, WIDTH, height, 3);
    if (filled > 0) {
      dc.setClip(right - filled, top, filled, height);
      Tide.ink(dc, Tide.LAVENDER, 1);
      dc.fillRoundedRectangle(LEFT, top, WIDTH, height, 3);
      dc.clearClip();
    }
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * WIDTH / days - 2, top, 4, height);
    }
  }
}
