import Toybox.Lang;

class CloudForecast {
  enum Compact {
    HOURS = 24,
    SECONDS_PER_HOUR = 3600,
    ROW_INDEX = 10,
    RAIN_INDEX = 11,
    MISSING = 255
  }

  private var samples as Array<Number?>;
  private var rain as Array<Numeric?> = new Array<Numeric?>[HOURS];
  private var firstHour as Number = 0;

  function initialize(rows as Array) {
    self.samples = new Array<Number?>[HOURS];
    if (rows.size() > 0) {
      self.firstHour = (rows[0] as Array)[0] as Number;
    }
    for (var i = 0; i < rows.size(); i++) {
      var row = rows[i] as Array;
      var seconds = (row[0] as Number) - self.firstHour;
      if (seconds >= 0 && seconds < HOURS * SECONDS_PER_HOUR && seconds % SECONDS_PER_HOUR == 0) {
        var index = seconds / SECONDS_PER_HOUR;
        if (row.size() > ROW_INDEX && row[ROW_INDEX] instanceof Number) {
          self.samples[index] = row[ROW_INDEX] as Number;
        }
        if (row.size() > RAIN_INDEX && row[RAIN_INDEX] != null && (row[RAIN_INDEX] instanceof Number || row[RAIN_INDEX] instanceof Float || row[RAIN_INDEX] instanceof Double)) {
          rain[index] = row[RAIN_INDEX] as Numeric;
        }
      }
    }
  }

  function at(timestamp as Number) as Number? {
    var index = indexFor(timestamp);
    return index == null ? null : samples[index];
  }

  function probabilityAt(timestamp as Number) as Numeric? {
    var index = indexFor(timestamp);
    return index == null ? null : rain[index];
  }

  private function indexFor(timestamp as Number) as Number? {
    var seconds = timestamp - self.firstHour;
    if (seconds < 0 || seconds >= HOURS * SECONDS_PER_HOUR) {
      return null;
    }
    return seconds / SECONDS_PER_HOUR;
  }
}
