import Toybox.Lang;
import Toybox.Math;

class Utils {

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
