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
function testHourlyPlotCacheAndRollover(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = 1791972000;
    var next = start + hour;
    var canvas = Graphics.createBufferedBitmap({:width => 390, :height => 280}).get() as BufferedBitmap;
    var dc = canvas.getDc();
    var weather = new WeatherModel();
    weather.sun = new SunModel(55.68, 12.57);

    var rows = new Array<Array>[26];
    for (var i = 0; i < rows.size(); i++) {
        rows[i] = cloudRow(start + i * hour, 0x323232, i == 0 ? 80 : 0, i == 0 ? 2.5 : 0.0);
    }
    weather.cloudForecast = new CloudForecast(rows);

    var plot = new ForecastPlot();
    var minutes = [0, 2, 15, 59];
    for (var i = 0; i < minutes.size(); i++) {
        var now = start + minutes[i] * 60;
        plot.draw(dc, weather, now, false, false);
        plot.draw(dc, weather, now, true, false);
        Test.assertEqual(start, plot.cachedActiveHour());
        Test.assertEqual(start, plot.cachedAodHour());
    }

    var refreshed = new WeatherModel();
    refreshed.sun = weather.sun;
    refreshed.cloudForecast = weather.cloudForecast;
    plot.draw(dc, refreshed, next - 1, false, true);
    Test.assertEqual(start, plot.cachedActiveHour());
    Test.assertEqual(weather, plot.cachedActiveForecast());

    plot.draw(dc, refreshed, next, false, true);
    Test.assertEqual(next, plot.cachedActiveHour());
    Test.assertEqual(refreshed, plot.cachedActiveForecast());
    Test.assertEqual(start, plot.cachedAodHour());

    plot.draw(dc, refreshed, next, true, false);
    Test.assertEqual(next, plot.cachedAodHour());

    var coldPlot = new ForecastPlot();
    coldPlot.draw(dc, weather, start, false, true);
    Test.assertEqual(start, coldPlot.cachedActiveHour());
    return true;
}

(:test)
class MeasuredSun extends SunModel {
    var sampleCount as Number = 0;

    function initialize(latitude as Float, longitude as Float) {
        SunModel.initialize(latitude, longitude);
    }

    function height(timestamp as Number) as Float {
        sampleCount += 1;
        return SunModel.height(timestamp);
    }
}

(:test)
function testSolarCacheReusesUnchangedLocationAndOverlappingHours(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = 1791972000;
    var plot = new ForecastPlot();
    var initial = new MeasuredSun(55.68, 12.57);
    var refreshed = new MeasuredSun(55.68, 12.57);
    var moved = new MeasuredSun(55.68, 15.57);

    plot.solarHeights(initial, start);
    Test.assertEqual(49, initial.sampleCount);
    plot.solarHeights(refreshed, start);
    Test.assertEqual(0, refreshed.sampleCount);
    var advanced = plot.solarHeights(refreshed, start + hour);
    Test.assertEqual(2, refreshed.sampleCount);

    var fresh = new ForecastPlot();
    var expected = fresh.solarHeights(initial, start + hour);
    for (var i = 0; i < expected.size(); i++) {
        Test.assertEqual(expected[i], advanced[i]);
    }

    var movedHeights = plot.solarHeights(moved, start + hour);
    Test.assertEqual(49, moved.sampleCount);
    Test.assert(movedHeights[24] != expected[24]);
    plot.solarHeights(moved, start);
    Test.assertEqual(98, moved.sampleCount);
    return true;
}

(:test)
function testWindArrowsUseTheHourUnderEachArrow(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = 1791972000;

    Test.assertEqual(8, ForecastPlot.WIND_ARROW_COUNT);
    for (var k = 0; k < ForecastPlot.WIND_ARROW_COUNT; k++) {
        Test.assertEqual(18 + k * 36, ForecastPlot.windArrowX(k));
        Test.assertEqual(start + (1 + k * 3) * hour, ForecastPlot.windArrowHour(start, k));
        Test.assertEqual(start + (2 + k * 3) * hour, ForecastPlot.windArrowHour(start + hour, k));
    }

    Test.assertEqual(2, ForecastPlot.windBarHeight(0.0));
    Test.assertEqual(2, ForecastPlot.windBarHeight(2.0));
    Test.assertEqual(4, ForecastPlot.windBarHeight(6.0));
    Test.assertEqual(8, ForecastPlot.windBarHeight(16.0));
    Test.assertEqual(8, ForecastPlot.windBarHeight(25.0));

    return true;
}

(:test)
function testWindColorThresholds(logger as Test.Logger) as Boolean {
    Test.assertEqual(0x5E7188, Tide.windColor(0.0, false));
    Test.assertEqual(0x8C9EB2, Tide.windColor(0.0, true));
    Test.assertEqual(0x5E7188, Tide.windColor(3.9, false));
    Test.assertEqual(0x8C9EB2, Tide.windColor(3.9, true));

    Test.assertEqual(0x3ABEA0, Tide.windColor(4.0, false));
    Test.assertEqual(0x60E4C4, Tide.windColor(4.0, true));
    Test.assertEqual(0x3ABEA0, Tide.windColor(6.9, false));
    Test.assertEqual(0x60E4C4, Tide.windColor(6.9, true));

    Test.assertEqual(0x82CC48, Tide.windColor(7.0, false));
    Test.assertEqual(0xA4E866, Tide.windColor(7.0, true));
    Test.assertEqual(0x82CC48, Tide.windColor(9.9, false));
    Test.assertEqual(0xA4E866, Tide.windColor(9.9, true));

    Test.assertEqual(Tide.SUN, Tide.windColor(10.0, false));
    Test.assertEqual(0xFFD260, Tide.windColor(10.0, true));
    Test.assertEqual(Tide.SUN, Tide.windColor(12.9, false));
    Test.assertEqual(0xFFD260, Tide.windColor(12.9, true));

    Test.assertEqual(Tide.CRIMSON, Tide.windColor(13.0, false));
    Test.assertEqual(0xFF6874, Tide.windColor(13.0, true));
    Test.assertEqual(Tide.CRIMSON, Tide.windColor(15.9, false));
    Test.assertEqual(0xFF6874, Tide.windColor(15.9, true));

    Test.assertEqual(0xE048A0, Tide.windColor(16.0, false));
    Test.assertEqual(0xF87CC6, Tide.windColor(16.0, true));
    Test.assertEqual(0xE048A0, Tide.windColor(25.0, false));
    Test.assertEqual(0xF87CC6, Tide.windColor(25.0, true));
    return true;
}
