import Toybox.Graphics;
import Toybox.Lang;

module Training {
  const LEFT as Number = 107;
  const WIDTH as Number = 176;
  const TOP as Number = 340;
  const HEIGHT as Number = 15;

  function draw(dc as Dc, models as IModelsRepository, dim as Boolean) as Void {
    var minute = models.minuteModel;
    var active = minute.activeMinutes;
    if (active.goal > 0) {
      drawMinutes(dc, active, models.dayModel.weekday, dim);
    }
    if (models.dayModel.hasWorkoutToday) {
      Tide.ink(dc, Tide.FOAM, 1);
      drawWing(dc, LEFT - 6, -1);
      drawWing(dc, LEFT + WIDTH + 6, 1);
    }
    if (!dim && minute.recoveryTime > 0) {
      drawRecovery(dc, minute.recoveryTime);
    }
  }

  function drawWing(dc as Dc, x as Number, side as Number) as Void {
    dc.fillPolygon([[x, TOP], [x + side * 22, TOP], [x + side * 17, TOP + 6], [x, TOP + 6]]);
    dc.fillPolygon([[x, TOP + 9], [x + side * 14, TOP + 9], [x + side * 9, TOP + 15], [x, TOP + 15]]);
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
    Tide.ink(dc, Tide.TRACK, 1);
    dc.fillRectangle(LEFT, top, WIDTH, height);
    if (previous > 0) {
      Tide.ink(dc, 0x397DA7, 1);
      dc.fillRectangle(LEFT, top, previous, height);
    }
    if (filled > previous) {
      Tide.ink(dc, Tide.FOAM, 1);
      dc.fillRectangle(LEFT + previous, top, filled - previous, height);
    }
    Tide.ink(dc, Tide.SUN, 1);
    if (completed == 0) {
      var marker = LEFT + Utils.scaleValue(weekday, 7, WIDTH);
      dc.fillPolygon([[marker - 9, TOP - 13], [marker + 9, TOP - 13], [marker, TOP - 3]]);
      if (progress * 7 < weekday * goal) {
        Tide.ink(dc, Graphics.COLOR_BLACK, 1);
        dc.fillPolygon([[marker - 4, TOP - 11], [marker + 4, TOP - 11], [marker, TOP - 7]]);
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
    Tide.ink(dc, Tide.TRACK, 1);
    dc.fillRectangle(LEFT, 361, WIDTH, 6);
    Tide.ink(dc, Tide.SLATE, 1);
    dc.fillRectangle(right - filled, 361, filled, 6);
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * WIDTH / days - 2, 361, 4, 6);
    }
  }
}
