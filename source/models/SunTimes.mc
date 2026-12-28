import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

class SunTimes {
  private var events as Array<Moment?> = new Array<Moment?>[4];

  function initialize(today as Moment, sun as SunModel?) {
    if (sun != null) {
      var here = sun.location();
      var tomorrow = today.add(new Time.Duration(36 * Gregorian.SECONDS_PER_HOUR));
      self.events[0] = Weather.getSunrise(here, today);
      self.events[1] = Weather.getSunset(here, today);
      self.events[2] = Weather.getSunrise(here, tomorrow);
      self.events[3] = Weather.getSunset(here, tomorrow);
    }
  }

  function isDaytime(now as Number) as Boolean {
    var sunrise = events[0];
    var sunset = events[1];
    return sunrise == null || sunset == null || (now >= sunrise.value() && now < sunset.value());
  }

  function isSunrise(event as Moment?) as Boolean? {
    if (event != null) {
      for (var i = 0; i < self.events.size(); i++) {
        if (self.events[i] == event) {
          return i % 2 == 0;
        }
      }
    }
    return null;
  }

  function next(now as Number) as Moment? {
    var elapsed = now - Gregorian.SECONDS_PER_HOUR;
    for (var i = 0; i < self.events.size(); i++) {
      var event = self.events[i];
      if (event != null && event.value() > elapsed) {
        return event;
      }
    }
    return null;
  }
}
