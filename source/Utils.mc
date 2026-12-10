import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;

class Utils {

  static function formatTimeMoment(moment as Moment?) as String {
    if (moment == null) {
      return "-:--";
    }
    var info = Gregorian.info(moment, Time.FORMAT_SHORT);
    return formatTime(info.hour, info.min);
  }

  static function formatTime(hour as Number, minute as Number) as String {
    return Lang.format("$1$:$2$", [
      hour,
      minute.format("%02d"),
    ]);
  }

  static function scaleValue(value as Numeric, oldScale as Numeric, newScale as Number) {
    return Math.round(value.toFloat() * newScale / oldScale).toNumber();
  }

}
