import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;

(:test)
function testLocalHourMarkersAcrossDstTransitions(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var location = new SunModel(55.68, 12.57).location();

    var springStart = 1774735200;
    var springMidnights = [] as Array<Number>;
    var springSixHours = [] as Array<Number>;
    for (var j = 0; j <= 24; j++) {
        var h = ForecastPlot.localHourAt(location, springStart + j * hour);
        if (h == 0) {
            springMidnights.add(j);
        } else if (h % 6 == 0) {
            springSixHours.add(j);
        }
    }
    Test.assertEqual(2, springMidnights.size());
    Test.assertEqual(1, springMidnights[0]);
    Test.assertEqual(24, springMidnights[1]);
    Test.assertEqual(3, springSixHours.size());
    Test.assertEqual(6, springSixHours[0]);
    Test.assertEqual(12, springSixHours[1]);
    Test.assertEqual(18, springSixHours[2]);
    Test.assertEqual(1, ForecastPlot.localHourAt(location, springStart + 2 * hour));
    Test.assertEqual(3, ForecastPlot.localHourAt(location, springStart + 3 * hour));

    var autumnStart = 1792875600;
    var autumnMidnights = [] as Array<Number>;
    var autumnSixHours = [] as Array<Number>;
    for (var j = 0; j <= 24; j++) {
        var h = ForecastPlot.localHourAt(location, autumnStart + j * hour);
        if (h == 0) {
            autumnMidnights.add(j);
        } else if (h % 6 == 0) {
            autumnSixHours.add(j);
        }
    }
    Test.assertEqual(1, autumnMidnights.size());
    Test.assertEqual(1, autumnMidnights[0]);
    Test.assertEqual(3, autumnSixHours.size());
    Test.assertEqual(8, autumnSixHours[0]);
    Test.assertEqual(14, autumnSixHours[1]);
    Test.assertEqual(20, autumnSixHours[2]);
    Test.assertEqual(2, ForecastPlot.localHourAt(location, autumnStart + 3 * hour));
    Test.assertEqual(2, ForecastPlot.localHourAt(location, autumnStart + 4 * hour));
    Test.assertEqual(0, ForecastPlot.localHourAt(location, autumnStart + 26 * hour));

    var expectedFallback = Gregorian.info(new Time.Moment(autumnStart), Time.FORMAT_SHORT).hour;
    Test.assertEqual(expectedFallback, ForecastPlot.localHourAt(null, autumnStart));
    return true;
}
