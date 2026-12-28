import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

(:test)
function testSunTimesKeepTheRecentEventThenAdvanceAcrossMidnight(logger as Test.Logger) as Boolean {
    var sun = new SunModel(55.68, 12.57);
    var times = new SunTimes(new Time.Moment(1782000000), sun);
    var sunrise = times.next(1782004200) as Time.Moment;
    var sunset = times.next(sunrise.value() + 3600) as Time.Moment;
    Test.assert((sunrise.value() - 1782008700).abs() < 600);
    Test.assert((sunset.value() - 1782071820).abs() < 600);
    Test.assert(!times.isDaytime(sunrise.value() - 1));
    Test.assert(times.isDaytime(sunrise.value()));
    Test.assert(times.isDaytime(sunset.value() - 1));
    Test.assert(!times.isDaytime(sunset.value()));
    var missing = new SunTimes(new Time.Moment(1782000000), null);
    Test.assert(missing.isDaytime(sunset.value() + 1));
    Test.assertEqual(true, times.isSunrise(sunrise));
    Test.assertEqual(false, times.isSunrise(sunset));
    var keptMorning = times.next(sunrise.value() + 3540);
    Test.assertEqual(sunrise.value(), (keptMorning as Time.Moment).value());
    Test.assertEqual(sunset.value(), (times.next(1782008700 + 7200) as Time.Moment).value());
    Test.assertEqual(false, times.isSunrise(times.next(sunrise.value() + 3600)));
    Test.assertEqual(true, times.isSunrise(times.next(sunset.value() + 3600)));

    var beforeMidnight = times.next(1782086340);
    var afterMidnight = times.next(1782086460);
    var tomorrowSunrise = beforeMidnight as Time.Moment;
    Test.assert((tomorrowSunrise.value() - 1782095100).abs() < 600);
    Test.assertEqual(tomorrowSunrise.value(), (afterMidnight as Time.Moment).value());
    var tomorrowSunset = times.next(tomorrowSunrise.value() + 3600) as Time.Moment;
    Test.assert(tomorrowSunset.value() > tomorrowSunrise.value());
    Test.assertEqual(true, times.isSunrise(afterMidnight));
    Test.assert(times.next(tomorrowSunset.value() + 3600) == null);
    Test.assertEqual(false, times.isSunrise(tomorrowSunset));
    Test.assert(times.isSunrise(null) == null);
    return true;
}
