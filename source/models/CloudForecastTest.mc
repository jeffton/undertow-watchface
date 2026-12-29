import Toybox.Lang;
import Toybox.Test;
import Toybox.Application.Storage;

(:test)
function testCloudsStayOnTheirUtcHour(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var start = 1764619200;
    var clouds = new CloudForecast([
        cloudRow(start, 0, 0, 0.0),
        cloudRow(start + hour + 60, 0x646464, 50, 1.2),
        cloudRow(start + 2 * hour, 0x0032FF, 37.5, 0.3),
        cloudRow(start + 3 * hour, null, null, null),
        cloudRow(start + 47 * hour, 0x506400, 100, 2.8),
        cloudRow(start + 48 * hour, 0x646464, 80, 1.5)
    ]);

    Test.assert(clouds.at(start - 1) == null);
    Test.assertEqual(0, clouds.at(start));
    Test.assertEqual(0, clouds.at(start + hour - 1));
    Test.assert(clouds.at(start + hour) == null);
    Test.assertEqual(0x0032FF, clouds.at(start + 2 * hour + 1800));
    Test.assert(clouds.at(start + 3 * hour) == null);
    Test.assertEqual(0x506400, clouds.at(start + 48 * hour - 1));
    Test.assert(clouds.at(start + 48 * hour) == null);

    Test.assert(clouds.probabilityAt(start - 1) == null);
    Test.assertEqual(0, clouds.probabilityAt(start));
    Test.assert(clouds.probabilityAt(start + hour) == null);
    Test.assertEqual(37.5, clouds.probabilityAt(start + 2 * hour));
    Test.assert(clouds.probabilityAt(start + 3 * hour) == null);
    Test.assertEqual(100, clouds.probabilityAt(start + 47 * hour));
    Test.assert(clouds.probabilityAt(start + 48 * hour) == null);

    Test.assert(clouds.amountAt(start - 1) == null);
    Test.assertEqual(0.0, clouds.amountAt(start));
    Test.assert(clouds.amountAt(start + hour) == null);
    Test.assertEqual(0.3, clouds.amountAt(start + 2 * hour));
    Test.assert(clouds.amountAt(start + 3 * hour) == null);
    Test.assertEqual(2.8, clouds.amountAt(start + 47 * hour));
    Test.assert(clouds.amountAt(start + 48 * hour) == null);

    var windy = new CloudForecast([
        windRow(start, 3.2, 20),
        windRow(start + hour + 60, 12.0, 270),
        windRow(start + 2 * hour, 14.5, 290),
        windRow(start + 3 * hour, null, null),
        windRow(start + 47 * hour, 7.5, 180),
        windRow(start + 48 * hour, 9.0, 90)
    ]);
    Test.assert(windy.windSpeedAt(start - 1) == null);
    Test.assertEqual(3.2, windy.windSpeedAt(start));
    Test.assertEqual(20, windy.windDirectionAt(start));
    Test.assertEqual(3.2, windy.windSpeedAt(start + hour - 1));
    Test.assert(windy.windSpeedAt(start + hour) == null);
    Test.assert(windy.windDirectionAt(start + hour) == null);
    Test.assertEqual(14.5, windy.windSpeedAt(start + 2 * hour + 1800));
    Test.assertEqual(290, windy.windDirectionAt(start + 2 * hour + 1800));
    Test.assert(windy.windSpeedAt(start + 3 * hour) == null);
    Test.assert(windy.windDirectionAt(start + 3 * hour) == null);
    Test.assertEqual(7.5, windy.windSpeedAt(start + 48 * hour - 1));
    Test.assertEqual(180, windy.windDirectionAt(start + 48 * hour - 1));
    Test.assert(windy.windSpeedAt(start + 48 * hour) == null);
    Test.assert(windy.windDirectionAt(start + 48 * hour) == null);
    return true;
}

(:test)
function testUpgradeIgnoresOldForecastAndAcceptsFreshSync(logger as Test.Logger) as Boolean {
    var hour = 1797843600;
    var legacy = {
        "requestTime" => hour,
        "forecast" => [[hour, null, null, null, 6, 8, 225, "cloudy", 0, 37, 0xCCDD00, 50.5, 0.9, 15]]
    };
    Storage.setValue("weather", legacy);
    try {
        var repo = new WeatherRepository();
        Test.assert(repo.getWeatherModel(hour).cloudForecast == null);
        getApp().onBackgroundData({
            "requestTime" => hour,
            "forecast" => [[hour, null, null, null, 6, 8, 225, "rain", 0, 0x14283C, 100, 0.9, 15]]
        });
        var clouds = repo.getWeatherModel(hour).cloudForecast as CloudForecast;
        Test.assertEqual(0x14283C, clouds.at(hour));
        Test.assertEqual(100, clouds.probabilityAt(hour));
        Test.assertEqual(0.9, clouds.amountAt(hour));
    } finally {
        Storage.deleteValue("weather");
        Storage.deleteValue(WakeSyncService.STORAGE_KEY);
    }
    return true;
}

(:test)
function testStoredFortyEightHoursAcrossMidnight(logger as Test.Logger) as Boolean {
    var hour = CloudForecast.SECONDS_PER_HOUR;
    var syncHour = 1797843600;
    var rows = new Array<Array>[48];
    for (var i = 0; i < rows.size(); i++) {
        rows[i] = [
            syncHour + i * hour,
            14.2,
            0.6,
            180,
            18.4,
            6.5,
            240,
            i % 4 == 0 ? "heavy rain" : null,
            i % 12,
            (i << 16) | 0x64FF,
            i % 3 == 0 ? null : i * 2.0,
            i % 3 == 0 ? null : i * 0.25,
            12.5
        ];
    }
    var syncBody = new WakeSyncService().getBody(0);
    Test.assertEqual(48, syncBody.get("hours"));

    getApp().onBackgroundData({
        "forecast" => rows,
        "requestPosition" => [55.68d, 12.57d],
        "requestTime" => syncHour + 1800
    });

    try {
        var repo = new WeatherRepository();
        var now = syncHour + 4 * hour + 1800;
        var weather = repo.getWeatherModel(now);
        var clouds = weather.cloudForecast as CloudForecast;
        Test.assert(weather.sun != null);
        Test.assertEqual(0x0464FF, clouds.at(now));
        Test.assertEqual(0x1B64FF, clouds.at(now + 23 * hour));
        Test.assertEqual(0x2F64FF, clouds.at(now + 43 * hour));
        Test.assert(clouds.at(now + 44 * hour) == null);
        Test.assertEqual(8.0, clouds.probabilityAt(now));
        Test.assert(clouds.probabilityAt(syncHour + 6 * hour) == null);
        Test.assertEqual(1.0, clouds.amountAt(now));
        Test.assert(clouds.amountAt(syncHour + 6 * hour) == null);
        Test.assertEqual(6.5, clouds.windSpeedAt(now));
        Test.assertEqual(240, clouds.windDirectionAt(now));
        Test.assertEqual(6.5, clouds.windSpeedAt(now + 43 * hour));
        Test.assert(clouds.windSpeedAt(now + 44 * hour) == null);

        var offlineNow = syncHour + 24 * hour + 1800;
        var offlineWeather = repo.getWeatherModel(offlineNow);
        var offlineClouds = offlineWeather.cloudForecast as CloudForecast;
        Test.assertEqual(0x1864FF, offlineClouds.at(offlineNow));
        Test.assertEqual(0x2F64FF, offlineClouds.at(offlineNow + 23 * hour));
        Test.assert(offlineClouds.at(offlineNow + 24 * hour) == null);
        Test.assertEqual(6.5, offlineClouds.windSpeedAt(offlineNow + 23 * hour));
        Test.assertEqual(240, offlineClouds.windDirectionAt(offlineNow + 23 * hour));
        Test.assert(offlineClouds.windSpeedAt(offlineNow + 24 * hour) == null);
    } finally {
        Storage.deleteValue(WakeSyncService.STORAGE_KEY);
    }
    return true;
}

(:test)
function testWeatherFormattingAndMissingCurrentHour(logger as Test.Logger) as Boolean {
    var start = 1797843600;
    var repo = new WeatherRepository();
    var data = {
        "forecast" => [
            [start + 3600, -0.6, 1.2, 180, -3.6, 12.4, 270, "heavy rain", 10.2, 0x323232, 85.5, 3.4, null],
            [start + 7200, -0.3, 0, 0, 0.2, 0, 0, "light rain", 0, 0, 0, 0, null],
            [start + 10800, 6.4, 0.4, 90, 12.4, 5, 45, "snow", 11, 0, null, null, null],
            [start + 14400, 9.6, 2.4, 315, 19.6, 8, 135, "thunder", 2, 0, 100, 2.8, null],
            [start + 18000, 9.6, 2.4, 315, 19.6, null, 90, "cloudy", 0.4, 0, 0, 0, null]
        ]
    };

    var weather = repo.parse(data, start + 1800);
    Test.assert(weather.uvIndex == null);
    Test.assertEqual("-", weather.temperature);
    Test.assert(weather.seaTemperature == null);
    Test.assert(weather.windSpeedValue == null);
    Test.assert(weather.waveHeight == null);
    Test.assert(weather.condition == null);
    Test.assertEqual(85.5, (weather.cloudForecast as CloudForecast).probabilityAt(start + 3600));

    weather = repo.parse(data, start + 3600);
    Test.assertEqual(10, weather.uvIndex);
    Test.assertEqual("-4°", weather.temperature);
    Test.assertEqual("-1°", weather.seaTemperature);
    Test.assertEqual("12", weather.windSpeed);
    Test.assertEqual(12.4, weather.windSpeedValue);
    Test.assertEqual("1.2", weather.waveHeight);
    Test.assertEqual("heavy rain", weather.condition);

    weather = repo.parse(data, start + 7200);
    Test.assertEqual(0, weather.uvIndex);
    Test.assertEqual("0", weather.windSpeed);
    Test.assertEqual(0, weather.windSpeedValue);
    Test.assertEqual("0°", weather.seaTemperature);
    Test.assertEqual("0.0", weather.waveHeight);

    weather = repo.parse(data, start + 10800);
    Test.assertEqual("6°", weather.seaTemperature);
    Test.assertEqual(5, weather.windSpeedValue);
    Test.assertEqual(11, weather.uvIndex);

    weather = repo.parse(data, start + 14400);
    Test.assertEqual("10°", weather.seaTemperature);
    Test.assertEqual(8, weather.windSpeedValue);

    weather = repo.parse(data, start + 18000);
    Test.assertEqual("-", weather.windSpeed);
    Test.assert(weather.windSpeedValue == null);
    Test.assertEqual(90, weather.windDirection);
    Test.assertEqual(0, weather.uvIndex);
    return true;
}

(:debug)
function cloudRow(timestamp as Number, layers as Number?, rain as Numeric?, amount as Numeric?) as Array<Numeric?> {
    return [timestamp, null, null, null, null, null, null, null, null, layers, rain, amount, null];
}

(:debug)
function windRow(timestamp as Number, speed as Numeric?, direction as Numeric?) as Array<Numeric?> {
    return [timestamp, null, null, null, null, speed, direction, null, null, 0, 0, 0.0, null];
}
