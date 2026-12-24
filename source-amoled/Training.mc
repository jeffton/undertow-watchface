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
      Tide.ink(dc, dim ? Tide.MIST : Tide.FOAM, 3);
      dc.drawLine(84, TOP + 6, 90, TOP + 12);
      dc.drawLine(90, TOP + 12, 100, TOP + 1);
      dc.drawLine(290, TOP + 6, 296, TOP + 12);
      dc.drawLine(296, TOP + 12, 306, TOP + 1);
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
    var past = dim ? Tide.DIM : Tide.SKY;
    var today = dim ? Tide.MIST : Tide.FOAM;
    Tide.ink(dc, dim ? Tide.TRACK : Tide.SLATE, 1);
    for (var x = filled; x < WIDTH; x += 6) {
      dc.fillRectangle(LEFT + x, TOP + 1, 2, 2);
      dc.fillRectangle(LEFT + x, TOP + 12, 2, 2);
      if (x + 4 < WIDTH) {
        dc.fillRectangle(LEFT + x + 3, TOP + 6, 2, 2);
      }
    }
    if (previous > 0) {
      dc.setClip(LEFT, TOP, previous, HEIGHT);
      Tide.ink(dc, past, 2);
      dc.drawRectangle(LEFT + 1, TOP + 1, previous, HEIGHT - 2);
      for (var i = 0; i < previous + HEIGHT; i += 6) {
        dc.drawLine(LEFT + i, TOP, LEFT + i - HEIGHT, TOP + HEIGHT);
      }
      dc.clearClip();
    }
    if (filled > previous) {
      Tide.ink(dc, today, 1);
      var inset = dim ? 4 : 0;
      dc.fillRectangle(LEFT + previous, TOP + inset, filled - previous, HEIGHT - inset * 2);
    }
    Tide.ink(dc, dim ? Tide.DUSK : Tide.SUN, 1);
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
    Tide.ink(dc, Tide.SLATE, 1);
    dc.fillRectangle(right - filled, 361, filled, 6);
    Tide.ink(dc, Graphics.COLOR_BLACK, 1);
    for (var i = 1; i < days; i++) {
      dc.fillRectangle(right - i * WIDTH / days - 2, 361, 4, 6);
    }
  }
}
