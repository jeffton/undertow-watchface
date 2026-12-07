import Toybox.Lang;
import Toybox.Test;

(:test)
function testCloudForecastKeepsHourlySlots(logger as Test.Logger) as Boolean {
    var hour = 3600;
    var start = 1764619200;
    var forecast = new CloudForecast([
        cloudRow(start - hour, 0x646464),
        cloudRow(start, 0),
        cloudRow(start + 2 * hour, 0x0032FF),
        cloudRow(start + 11 * hour, 0x646464),
        cloudRow(start + 12 * hour, 0x010101)
    ], start);

    Test.assert(forecast.hasLayers);
    Test.assertEqual(12, forecast.samples.size());
    Test.assertEqual(0, forecast.samples[0]);
    Test.assert(forecast.samples[1] == null);
    Test.assertEqual(0x0032FF, forecast.samples[2]);
    Test.assertEqual(0x646464, forecast.samples[11]);
    return true;
}

(:test)
function testMissingCloudsAreNotClearSkies(logger as Test.Logger) as Boolean {
    var start = 1764619200;
    var forecast = new CloudForecast([
        [start, null, null, null, 8, 3, 10, "clear", 0, 0],
        cloudRow(start + 3600, null)
    ], start);

    Test.assert(!forecast.hasLayers);
    return true;
}

(:debug)
function cloudRow(timestamp as Number, layers as Number?) as Array<Number?> {
    return [timestamp, null, null, null, null, null, null, null, null, null, layers];
}
