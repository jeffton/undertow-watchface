import Toybox.Lang;
import Toybox.Time;
import Toybox.System;

class UpdateTime {

  enum Diff {
    EQUAL,
    SECOND,
    MINUTE,
    TEN_MINUTES,
    DAY
  }

  var clockTime as ClockTime;
  var today as Moment;

  function initialize() {
    self.clockTime = System.getClockTime();
    self.today = Time.today();
  }

  function advance() as Diff {
    var previous = clockTime;
    var previousDay = today;
    self.clockTime = System.getClockTime();
    self.today = Time.today();
    if (previousDay.compare(today) != 0) {
      return DAY;
    }
    if (previous.hour != clockTime.hour || previous.min != clockTime.min) {
      if (previous.hour != clockTime.hour || (previous.min / 10) != (clockTime.min / 10)) {
        return TEN_MINUTES;
      }
      return MINUTE;
    }
    return previous.sec == clockTime.sec ? EQUAL : SECOND;
  }
}
