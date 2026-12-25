import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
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

    var springWindow = ForecastPlot.computeTickHours(location, springStart);
    var autumnWindow = ForecastPlot.computeTickHours(location, autumnStart);
    var normalStart = 1781946000;
    var normalWindow = ForecastPlot.computeTickHours(location, normalStart);
    for (var j = 0; j <= 24; j++) {
        Test.assertEqual(ForecastPlot.localHourAt(location, springStart + j * hour), springWindow[j]);
        Test.assertEqual(ForecastPlot.localHourAt(location, autumnStart + j * hour), autumnWindow[j]);
        Test.assertEqual(ForecastPlot.localHourAt(location, normalStart + j * hour), normalWindow[j]);
    }

    var expectedFallback = Gregorian.info(new Time.Moment(autumnStart), Time.FORMAT_SHORT).hour;
    Test.assertEqual(expectedFallback, ForecastPlot.localHourAt(null, autumnStart));
    return true;
}

(:test)
function testIconsAndForecastMemoryHeadroom(logger as Test.Logger) as Boolean {
    var icons = new Icons();
    for (var d = 0; d < 10; d++) {
        icons.hourDigit(d, false);
        icons.minDigit(d, false);
        icons.hourDigit(d, true);
        icons.minDigit(d, true);
    }
    icons.notifBitmap(true, false);
    icons.notifBitmap(true, true);
    var plot = new ForecastPlot();
    var stats = System.getSystemStats();
    logger.debug("Heap used=" + stats.usedMemory + " free=" + stats.freeMemory + " total=" + stats.totalMemory);
    Test.assert(plot != null);
    Test.assert(stats.usedMemory < 100000);
    return true;
}

(:test)
function testSlotNormalizationRolloverAndDeferredWake(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var baseHour = 1791972000;

    var startInfo = ForecastPlot.normalizeSlot(baseHour);
    Test.assertEqual(baseHour, startInfo[0]);
    Test.assertEqual(0, startInfo[1]);

    var beforeRollover = ForecastPlot.normalizeSlot(baseHour + 3449);
    Test.assertEqual(baseHour, beforeRollover[0]);
    Test.assertEqual(11, beforeRollover[1]);

    var atRollover = ForecastPlot.normalizeSlot(baseHour + 3450);
    Test.assertEqual(baseHour + hour, atRollover[0]);
    Test.assertEqual(0, atRollover[1]);
    Test.assertEqual(beforeRollover[2] + 1, atRollover[2]);

    var atNextHour = ForecastPlot.normalizeSlot(baseHour + hour);
    Test.assertEqual(baseHour + hour, atNextHour[0]);
    Test.assertEqual(0, atNextHour[1]);
    Test.assertEqual(atRollover[2], atNextHour[2]);

    var canvas = Graphics.createBufferedBitmap({:width => 390, :height => 280}).get() as BufferedBitmap;
    var dc = canvas.getDc();

    var weather1 = new WeatherModel();
    weather1.sun = new SunModel(55.68, 12.57);
    var rows = new Array<Array>[26];
    for (var i = 0; i < 26; i++) {
        rows[i] = cloudRow(baseHour + i * hour, 0x323232, i == 25 ? 80 : 0);
    }
    weather1.cloudForecast = new CloudForecast(rows);

    var plot = new ForecastPlot();
    plot.draw(dc, weather1, baseHour + 3450, false, false);
    Test.assertEqual(atRollover[2], plot.cachedActiveSlot());

    var later = baseHour + hour + 600;
    var laterSlot = ForecastPlot.normalizeSlot(later)[2];
    Test.assert(laterSlot != atRollover[2]);

    plot.draw(dc, weather1, later, true, false);
    Test.assertEqual(laterSlot, plot.cachedAodSlot());
    Test.assertEqual(atRollover[2], plot.cachedActiveSlot());

    var weather2 = new WeatherModel();
    weather2.sun = weather1.sun;
    weather2.cloudForecast = weather1.cloudForecast;

    plot.draw(dc, weather2, later, false, true);
    Test.assertEqual(atRollover[2], plot.cachedActiveSlot());
    Test.assertEqual(weather1, plot.cachedActiveForecast());

    plot.draw(dc, weather2, later + 1, false, false);
    Test.assertEqual(laterSlot, plot.cachedActiveSlot());
    Test.assertEqual(weather2, plot.cachedActiveForecast());

    var coldPlot = new ForecastPlot();
    coldPlot.draw(dc, weather2, later, false, true);
    Test.assertEqual(laterSlot, coldPlot.cachedActiveSlot());
    Test.assertEqual(weather2, coldPlot.cachedActiveForecast());
    return true;
}
