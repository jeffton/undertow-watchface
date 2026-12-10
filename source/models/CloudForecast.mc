import Toybox.Lang;

class CloudForecast {
  enum Compact {
    HOURS = 24,
    SECONDS_PER_HOUR = 3600,
    ROW_INDEX = 10,
    MISSING = 255
  }

  private var samples as Array<Number?>;
  private var firstHour as Number = 0;

  function initialize(rows as Array) {
    self.samples = new Array<Number?>[HOURS];
    if (rows.size() > 0) {
      self.firstHour = (rows[0] as Array)[0] as Number;
    }
    for (var i = 0; i < rows.size(); i++) {
      var row = rows[i] as Array;
      if (row.size() <= ROW_INDEX || !(row[ROW_INDEX] instanceof Number)) {
        continue;
      }

      var seconds = (row[0] as Number) - self.firstHour;
      if (seconds >= 0 && seconds < HOURS * SECONDS_PER_HOUR && seconds % SECONDS_PER_HOUR == 0) {
        self.samples[seconds / SECONDS_PER_HOUR] = row[ROW_INDEX] as Number;
      }
    }
  }

  function at(timestamp as Number) as Number? {
    var seconds = timestamp - self.firstHour;
    if (seconds < 0 || seconds >= HOURS * SECONDS_PER_HOUR) {
      return null;
    }
    return self.samples[seconds / SECONDS_PER_HOUR];
  }
}
