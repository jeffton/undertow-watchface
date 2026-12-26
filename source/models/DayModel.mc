import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

class DayModel {
  var date as String;
  var weekday as Number;

  function initialize(updateTime as UpdateTime) {
    self.date = getDate(updateTime.today);
    self.weekday = getWeekday(updateTime.today);
  }

  private function getDate(today as Moment) {
    var dateInfo = Gregorian.info(today, Time.FORMAT_MEDIUM);
    return Lang.format("$1$ $2$", [dateInfo.day_of_week, dateInfo.day]).toUpper();
  }

  private function getWeekday(today as Moment) as Number {
    var info = Gregorian.info(today, Time.FORMAT_SHORT);
    var day = info.day_of_week - 1; // this gets us 0 = sunday, 1 = monday, ...
    if (day == 0) {
      day = 7;
    }
    return day;
  }

}