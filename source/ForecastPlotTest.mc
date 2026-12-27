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

    var first = ForecastPlot.slotAt(baseHour);
    Test.assertEqual(baseHour, first * 300);
    Test.assertEqual(0, first % 12);
    var beforeRollover = ForecastPlot.slotAt(baseHour + 3449);
    Test.assertEqual(first + 11, beforeRollover);
    Test.assertEqual(11, beforeRollover % 12);
    var atRollover = ForecastPlot.slotAt(baseHour + 3450);
    Test.assertEqual(baseHour + hour, atRollover * 300);
    Test.assertEqual(0, atRollover % 12);
    Test.assertEqual(beforeRollover + 1, atRollover);
    var nextHour = ForecastPlot.slotAt(baseHour + hour);
    Test.assertEqual(baseHour + hour, nextHour * 300);
    Test.assertEqual(0, nextHour % 12);
    Test.assertEqual(atRollover, nextHour);

    var canvas = Graphics.createBufferedBitmap({:width => 390, :height => 280}).get() as BufferedBitmap;
    var dc = canvas.getDc();

    var weather1 = new WeatherModel();
    weather1.sun = new SunModel(55.68, 12.57);
    var rows = new Array<Array>[26];
    for (var i = 0; i < 26; i++) {
        rows[i] = cloudRow(baseHour + i * hour, 0x323232, i == 25 ? 80 : 0, i == 25 ? 2.5 : 0.0);
    }
    weather1.cloudForecast = new CloudForecast(rows);

    var plot = new ForecastPlot();
    plot.draw(dc, weather1, baseHour + 3450, false, false);
    Test.assertEqual(atRollover, plot.cachedActiveSlot());

    var later = baseHour + hour + 600;
    var laterSlot = ForecastPlot.slotAt(later);
    Test.assert(laterSlot != atRollover);

    plot.draw(dc, weather1, later, true, false);
    Test.assertEqual(laterSlot, plot.cachedAodSlot());
    Test.assertEqual(atRollover, plot.cachedActiveSlot());

    var weather2 = new WeatherModel();
    weather2.sun = weather1.sun;
    weather2.cloudForecast = weather1.cloudForecast;

    plot.draw(dc, weather2, later, false, true);
    Test.assertEqual(atRollover, plot.cachedActiveSlot());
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

(:test)
function testWindArrowsEvenSpacingAndHourSnapping(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var baseHour = 1791972000;

    Test.assertEqual(8, ForecastPlot.WIND_ARROW_COUNT);
    Test.assertEqual(18, ForecastPlot.windArrowX(0));
    Test.assertEqual(270, ForecastPlot.windArrowX(7));
    for (var k = 1; k < ForecastPlot.WIND_ARROW_COUNT; k++) {
        Test.assertEqual(36, ForecastPlot.windArrowX(k) - ForecastPlot.windArrowX(k - 1));
    }

    var slotAtZero = ForecastPlot.slotAt(baseHour);
    for (var offset = 0; offset < 12; offset++) {
        var slot = slotAtZero + offset;
        var expectedFirstOffset = offset < 6 ? 1 : 2;
        for (var k = 0; k < ForecastPlot.WIND_ARROW_COUNT; k++) {
            var expected = baseHour + (expectedFirstOffset + k * 3) * hour;
            Test.assertEqual(expected, ForecastPlot.windArrowHour(slot, k));
        }
    }

    var atRollover = ForecastPlot.slotAt(baseHour + 3450);
    var beforeRollover = ForecastPlot.slotAt(baseHour + 3449);
    Test.assertEqual(ForecastPlot.windArrowHour(beforeRollover, 0), ForecastPlot.windArrowHour(atRollover, 0));
    Test.assertEqual(baseHour + 2 * hour, ForecastPlot.windArrowHour(atRollover, 0));
    Test.assertEqual(baseHour + 23 * hour, ForecastPlot.windArrowHour(atRollover, 7));

    var springDstSlot = ForecastPlot.slotAt(1774735200 + 1800);
    for (var k = 0; k < ForecastPlot.WIND_ARROW_COUNT; k++) {
        Test.assertEqual(1774735200 + (2 + k * 3) * hour, ForecastPlot.windArrowHour(springDstSlot, k));
    }

    Test.assertEqual(2, ForecastPlot.windBarHeight(0.0));
    Test.assertEqual(2, ForecastPlot.windBarHeight(2.0));
    Test.assertEqual(4, ForecastPlot.windBarHeight(6.0));
    Test.assertEqual(8, ForecastPlot.windBarHeight(16.0));
    Test.assertEqual(8, ForecastPlot.windBarHeight(25.0));

    var active0First = ForecastPlot.windBarSpan(0, 0, false) as [Number, Number];
    var active0Last = ForecastPlot.windBarSpan(23, 0, false) as [Number, Number];
    Test.assertEqual(4, active0First[0]);
    Test.assertEqual(11, active0First[1]);
    Test.assertEqual(280, active0Last[0]);
    Test.assertEqual(12, active0Last[1]);
    Test.assert(ForecastPlot.windBarSpan(24, 0, false) == null);

    var active1First = ForecastPlot.windBarSpan(0, 1, false) as [Number, Number];
    var active1Last = ForecastPlot.windBarSpan(24, 1, false) as [Number, Number];
    var aod1Last = ForecastPlot.windBarSpan(24, 1, true) as [Number, Number];
    Test.assertEqual(4, active1First[0]);
    Test.assertEqual(10, active1First[1]);
    Test.assertEqual(291, active1Last[0]);
    Test.assertEqual(1, active1Last[1]);
    Test.assertEqual(291, aod1Last[0]);
    Test.assertEqual(1, aod1Last[1]);

    var active11First = ForecastPlot.windBarSpan(0, 11, false) as [Number, Number];
    var active11Second = ForecastPlot.windBarSpan(1, 11, false) as [Number, Number];
    var active11Last = ForecastPlot.windBarSpan(24, 11, false) as [Number, Number];
    var aod11First = ForecastPlot.windBarSpan(0, 11, true) as [Number, Number];
    var aod11Second = ForecastPlot.windBarSpan(1, 11, true) as [Number, Number];
    Test.assertEqual(4, active11First[0]);
    Test.assertEqual(1, active11First[1]);
    Test.assertEqual(5, active11Second[0]);
    Test.assertEqual(11, active11Second[1]);
    Test.assertEqual(281, active11Last[0]);
    Test.assertEqual(11, active11Last[1]);
    Test.assertEqual(4, aod11First[0]);
    Test.assertEqual(1, aod11First[1]);
    Test.assertEqual(5, aod11Second[0]);
    Test.assertEqual(12, aod11Second[1]);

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
