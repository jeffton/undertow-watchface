import Toybox.Lang;
import Toybox.Test;
import Toybox.Application.Storage;

(:test)
function testCloudsStayOnTheirUtcHour(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = 1764619200;
    var clouds = new CloudForecast([
        cloudRow(start, 0),
        cloudRow(start + hour + 60, 0x646464),
        cloudRow(start + 2 * hour, 0x0032FF),
        cloudRow(start + 23 * hour, 0x506400),
        cloudRow(start + 24 * hour, 0x646464)
    ]);

    Test.assert(clouds.at(start - 1) == null);
    Test.assertEqual(0, clouds.at(start));
    Test.assertEqual(0, clouds.at(start + hour - 1));
    Test.assert(clouds.at(start + hour) == null);
    Test.assertEqual(0x0032FF, clouds.at(start + 2 * hour + 1800));
    Test.assertEqual(0x506400, clouds.at(start + 24 * hour - 1));
    Test.assert(clouds.at(start + 24 * hour) == null);
    return true;
}

(:test)
function testStoredTwentyFourHoursAfterMidnight(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var syncHour = 1797843600;
    var rows = new Array<Array>[CloudForecast.HOURS];
    for (var i = 0; i < rows.size(); i++) {
        rows[i] = cloudRow(syncHour + i * hour, (i << 16) | 0x64FF);
    }
    getApp().onBackgroundData({
        "forecast" => rows,
        "requestPosition" => [55.68d, 12.57d],
        "requestTime" => syncHour + 1800
    });

    try {
        var repo = new WeatherRepository();
        var now = syncHour + 12 * hour + 1800;
        var weather = repo.getWeatherModel(now);
        var clouds = weather.cloudForecast as CloudForecast;
        Test.assert(weather.sun != null);
        Test.assertEqual(0x0C64FF, clouds.at(now));
        Test.assertEqual(0x0F64FF, clouds.at(now + 3 * hour));
        Test.assertEqual(0x1764FF, clouds.at(now + 11 * hour));
        Test.assert(clouds.at(now + 12 * hour - 1) == null);
        var earlier = repo.getWeatherModel(syncHour + 1800);
        Test.assertEqual(0x0064FF, (earlier.cloudForecast as CloudForecast).at(syncHour + 1800));
    } finally {
        Storage.deleteValue("weather");
    }
    return true;
}

(:test)
function testMissingCurrentWeatherDoesNotShowFutureBadges(logger as Test.Logger) as Boolean {
    var start = 1797843600;
    var repo = new WeatherRepository();
    repo.onWeatherUpdated({
        "forecast" => [[start + 3600, null, null, null, 8, 3, 10, "rain", 4, 99, null]]
    });

    var weather = repo.getWeatherModel(start + 1800);
    Test.assert(weather.uvIndex == null);
    Test.assert(weather.precipitation == null);
    Test.assertEqual("8°", weather.temperature);
    Test.assertEqual("rain", weather.condition);

    weather = repo.getWeatherModel(start + 3600);
    Test.assertEqual(4, weather.uvIndex);
    Test.assertEqual(99, weather.precipitation);
    return true;
}

(:debug)
function cloudRow(timestamp as Number, layers as Number?) as Array<Number?> {
    return [timestamp, null, null, null, null, null, null, null, null, null, layers];
}
