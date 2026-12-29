import Toybox.Lang;
import Toybox.Test;

(:test)
function testHourlyWeatherIcons(logger as Test.Logger) as Boolean {
    var repo = new WeatherRepository();
    var icons = new Icons();
    var hour = 1797843600;
    var conditions = [
        ["clear", Rez.Drawables.WeatherSun, Rez.Drawables.WeatherMoon],
        ["fair", Rez.Drawables.WeatherSun, Rez.Drawables.WeatherMoon],
        ["partly cloudy 20", Rez.Drawables.WeatherSun20, Rez.Drawables.WeatherMoon20],
        ["partly cloudy", Rez.Drawables.WeatherSun40, Rez.Drawables.WeatherMoon40],
        ["partly cloudy 40", Rez.Drawables.WeatherSun40, Rez.Drawables.WeatherMoon40],
        ["partly cloudy 60", Rez.Drawables.WeatherSun60, Rez.Drawables.WeatherMoon60],
        ["partly cloudy 80", Rez.Drawables.WeatherSun80, Rez.Drawables.WeatherMoon80],
        ["cloudy", Rez.Drawables.WeatherCloud, Rez.Drawables.WeatherCloud],
        ["heavy clouds", Rez.Drawables.WeatherCloudLow, Rez.Drawables.WeatherCloudLow],
        ["high clouds", Rez.Drawables.WeatherCloudHigh, Rez.Drawables.WeatherCloudHigh],
        ["unclassified", Rez.Drawables.WeatherCloud, Rez.Drawables.WeatherCloud],
        ["rain", Rez.Drawables.WeatherRainLight, Rez.Drawables.WeatherRainLight],
        ["heavy rain", Rez.Drawables.WeatherRain, Rez.Drawables.WeatherRain]
    ] as Array<[String, ResourceId, ResourceId]>;
    for (var i = 0; i < conditions.size(); i++) {
        var row = conditions[i];
        var weather = repo.parse({
            "forecast" => [
                [hour - 3600, null, null, null, 2, 1, 180, "fog", 0, 0, 0, 0, 0],
                [hour, null, null, null, 7, 4, 90, row[0], 1, 0x646464, 0, 0, null],
                [hour + 3600, null, null, null, 8, 6, 90, "snow", 0, 0, 0, 0, 0]
            ]
        }, hour + 3599);
        Test.assertEqual(row[1], Icons.weatherResource(weather.condition, true));
        Test.assertEqual(row[2], Icons.weatherResource(weather.condition, false));
        var icon = icons.weatherBitmap(weather.condition, false);
        Test.assert(icon != null && icon.getWidth() == 28 && icon.getHeight() == 24);
    }
    Test.assert(icons.weatherBitmap(null, true) == null);
    return true;
}
