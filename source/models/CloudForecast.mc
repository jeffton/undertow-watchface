import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

class CloudForecast {
  enum Compact {
    HOURS = 12,
    SECONDS_PER_HOUR = 3600,
    ROW_INDEX = 10,
    MISSING = 255
  }

  var samples as Array<Number?>;
  var hasLayers as Boolean = false;
  var firstLabel as String = "";
  var lastLabel as String = "";

  function initialize(rows as Array, firstHour as Number) {
    samples = new Array<Number?>[HOURS];
    for (var i = 0; i < rows.size(); i++) {
      var row = rows[i] as Array;
      if (row.size() <= ROW_INDEX || !(row[ROW_INDEX] instanceof Number)) {
        continue;
      }

      var seconds = (row[0] as Number) - firstHour;
      if (seconds >= 0 && seconds < HOURS * SECONDS_PER_HOUR) {
        samples[seconds / SECONDS_PER_HOUR] = row[ROW_INDEX] as Number;
        hasLayers = true;
      }
    }

    if (hasLayers) {
      firstLabel = makeHourLabel(firstHour);
      lastLabel = makeHourLabel(firstHour + (HOURS - 1) * SECONDS_PER_HOUR);
    }
  }

  private function makeHourLabel(timestamp as Number) as String {
    var moment = new Time.Moment(timestamp);
    return Gregorian.info(moment, Time.FORMAT_SHORT).hour.format("%02d");
  }
}
