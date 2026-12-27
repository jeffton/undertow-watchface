import Toybox.Lang;

class WeatherModel {
  var seaTemperature as String?;
  var temperature as String = "-";
  var windSpeed as String = "-";
  var windSpeedValue as Numeric?;
  var windDirection as Numeric?;
  var condition as String?;
  var waveHeight as String = "-";
  var waveDirection as Numeric?;
  var uvIndex as Number?;
  var cloudForecast as CloudForecast?;
  var sun as SunModel?;

  function initialize() {}
}
