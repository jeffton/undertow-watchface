import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

(:test)
function testSunTimesKeepTheRecentEventThenAdvanceAcrossMidnight(logger as Test.Logger) as Boolean {
    var sun = new SunModel(55.68, 12.57);
    var times = new SunTimes(new Time.Moment(1782000000), sun);
    var morning = times.next(1782004200);
    var sunrise = morning[0] as Time.Moment;
    var sunset = morning[1] as Time.Moment;
    Test.assert((sunrise.value() - 1782008700).abs() < 600);
    Test.assert((sunset.value() - 1782071820).abs() < 600);
    Test.assertEqual(true, times.isSunrise(sunrise));
    Test.assertEqual(false, times.isSunrise(sunset));
    var keptMorning = times.next(sunrise.value() + 3540);
    var advanced = times.next(sunrise.value() + 3600);
    Test.assertEqual(sunrise.value(), (keptMorning[0] as Time.Moment).value());
    Test.assertEqual(sunset.value(), (advanced[0] as Time.Moment).value());
    Test.assertEqual(false, times.isSunrise(advanced[0]));
    Test.assertEqual(true, times.isSunrise(advanced[1]));

    var beforeMidnight = times.next(1782086340);
    var afterMidnight = times.next(1782086460);
    var tomorrowSunrise = beforeMidnight[0] as Time.Moment;
    Test.assert((tomorrowSunrise.value() - 1782095100).abs() < 600);
    Test.assertEqual(tomorrowSunrise.value(), (afterMidnight[0] as Time.Moment).value());
    Test.assert((afterMidnight[1] as Time.Moment).value() > tomorrowSunrise.value());
    Test.assertEqual(true, times.isSunrise(afterMidnight[0]));
    Test.assertEqual(false, times.isSunrise(afterMidnight[1]));
    Test.assert(times.isSunrise(null) == null);
    return true;
}
