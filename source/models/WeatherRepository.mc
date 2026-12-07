import Toybox.Time;
import Toybox.Lang;
import Toybox.Application.Storage;
import Toybox.Position;

class WeatherRepository {
  var weatherData as Dictionary?;
  const FORECAST_IDX_TIME as Number = 0;
  const FORECAST_IDX_SEA_TEMPERATURE as Number = 1;
  const FORECAST_IDX_WAVE_HEIGHT as Number = 2;
  const FORECAST_IDX_WAVE_DIRECTION as Number = 3;
  const FORECAST_IDX_TEMPERATURE as Number = 4;
  const FORECAST_IDX_WIND_SPEED as Number = 5;
  const FORECAST_IDX_WIND_DIRECTION as Number = 6;
  const FORECAST_IDX_CONDITION as Number = 7;
  const FORECAST_IDX_UV_INDEX as Number = 8;
  const FORECAST_IDX_PRECIPITATION as Number = 9;

  function initialize() {
    self.weatherData = Storage.getValue("weather") as Dictionary?;
  }

  function update() {
    new WakeSyncService().update(self.weatherData);
  }

  function onWeatherUpdated(data as Dictionary) as Void {
    self.weatherData = data;
  }

  function getLocation() as Position.Location? {
    if (self.weatherData == null) {
      return null;
    }

    var requestPosition = self.weatherData.get("requestPosition") as [Double, Double];
    return new Position.Location({
      :latitude => requestPosition[0],
      :longitude => requestPosition[1],
      :format => :degrees
    });
  }

  function getWeatherModel() as WeatherModel {
    var model = new WeatherModel();
    if (self.weatherData == null) {
      return model;
    }

    var hours = self.weatherData.get("forecast");
    if (!(hours instanceof Array)) {
      return model;
    }

    var now = Time.now().value();
    var firstHour = now - now % CloudForecast.SECONDS_PER_HOUR;
    var cloudForecast = new CloudForecast(hours, firstHour);
    if (cloudForecast.hasLayers) {
      model.cloudForecast = cloudForecast;
    }

    var forecast = findNextForecast(hours, firstHour);
    if (forecast == null) {
      return model;
    }

    var seaTemp = getForecastValue(forecast, FORECAST_IDX_SEA_TEMPERATURE);
    if (seaTemp != null) {
      if (seaTemp < 9.95) {
        // 1 decimal:
        model.seaTemperature = (seaTemp as Float).format("%.1f") + "°";
      } else {
        // 0 decimals:
        model.seaTemperature = Math.round(seaTemp as Float).format("%i") + "°";
      }
    }

    var temp = getForecastValue(forecast, FORECAST_IDX_TEMPERATURE);
    if (temp != null) {
      model.temperature = Math.round(temp as Float).format("%i") + "°";
    }

    var wSpeed = getForecastValue(forecast, FORECAST_IDX_WIND_SPEED);
    if (wSpeed != null) {
      model.windSpeed = Math.round(wSpeed as Float).format("%i");
    }

    var waveHeight = getForecastValue(forecast, FORECAST_IDX_WAVE_HEIGHT);
    if (waveHeight != null) {
      model.waveHeight = (waveHeight as Float).format("%.1f");
    }

    model.waveDirection = getForecastValue(forecast, FORECAST_IDX_WAVE_DIRECTION) as Numeric?;
    model.windDirection = getForecastValue(forecast, FORECAST_IDX_WIND_DIRECTION) as Numeric?;
    model.condition = getForecastValue(forecast, FORECAST_IDX_CONDITION) as String?;

    model.precipitation = getForecastValue(forecast, FORECAST_IDX_PRECIPITATION) as Numeric?;
    var uvIndex = getForecastValue(forecast, FORECAST_IDX_UV_INDEX) as Number?;
    if (uvIndex != null) {
      model.uvIndex = Math.round(uvIndex).toNumber();
    }

    return model;
  }
 
  private function findNextForecast(hours as Array, firstHour as Number) as Array? {
    for (var i = 0; i < hours.size(); i++) {
      var entry = hours[i];
      if (entry instanceof Array && entry.size() > FORECAST_IDX_TIME) {
        var time = entry[FORECAST_IDX_TIME];
        if (time instanceof Number && firstHour <= time) {
          return entry;
        }
      }
    }
    return null;
  }

  private function getForecastValue(forecast as Array?, idx as Number) {
    if (forecast != null && forecast.size() > idx) {
      return forecast[idx];
    }
    return null;
  }
}
