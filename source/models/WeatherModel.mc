import Toybox.Lang;

class WeatherModel {
  var seaTemperature as String?;
  var temperature as String = "-";
  var windSpeed as String = "-";
  var windDirection as Numeric?;
  var condition as String?;
  var waveHeight as String = "-";
  var waveDirection as Numeric?;
  var uvIndex as Number?;
  var precipitation as Numeric?;
  var cloudForecast as CloudForecast?;
  var sun as SunModel?;

  function initialize() {}
}
