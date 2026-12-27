import Toybox.Lang;
import Toybox.Application.Storage;
import Toybox.Math;

class WeatherRepository {
  private var lastRequestTime as Number?;
  const FORECAST_IDX_TIME as Number = 0;
  const FORECAST_IDX_SEA_TEMPERATURE as Number = 1;
  const FORECAST_IDX_WAVE_HEIGHT as Number = 2;
  const FORECAST_IDX_WAVE_DIRECTION as Number = 3;
  const FORECAST_IDX_TEMPERATURE as Number = 4;
  const FORECAST_IDX_WIND_SPEED as Number = 5;
  const FORECAST_IDX_WIND_DIRECTION as Number = 6;
  const FORECAST_IDX_CONDITION as Number = 7;
  const FORECAST_IDX_UV_INDEX as Number = 8;

  function update() as Void {
    new WakeSyncService().update(lastRequestTime);
  }

  function getWeatherModel(now as Number) as WeatherModel {
    return parse(Storage.getValue("weather") as Dictionary?, now);
  }

  function parse(data as Dictionary?, now as Number) as WeatherModel {
    var model = new WeatherModel();
    lastRequestTime = WakeSyncService.requestTime(data);
    if (data == null) {
      return model;
    }

    var position = data.get("requestPosition") as [Double, Double]?;
    if (position != null) {
      model.sun = new SunModel(position[0].toFloat(), position[1].toFloat());
    }

    var hours = data.get("forecast") as Array;
    var firstHour = now - now % CloudForecast.SECONDS_PER_HOUR;
    model.cloudForecast = new CloudForecast(hours);

    var forecast = findNextForecast(hours, firstHour);
    if (forecast == null) {
      return model;
    }

    var seaTemp = getForecastValue(forecast, FORECAST_IDX_SEA_TEMPERATURE);
    if (seaTemp != null) {
      model.seaTemperature = Math.round((seaTemp as Numeric).toFloat()).toNumber().format("%i") + "°";
    }

    var temp = getForecastValue(forecast, FORECAST_IDX_TEMPERATURE);
    if (temp != null) {
      model.temperature = Math.round((temp as Numeric).toFloat()).toNumber().format("%i") + "°";
    }

    var wSpeed = getForecastValue(forecast, FORECAST_IDX_WIND_SPEED);
    if (wSpeed != null) {
      model.windSpeedValue = wSpeed as Numeric;
      model.windSpeed = Math.round((wSpeed as Numeric).toFloat()).toNumber().format("%i");
    }

    var waveHeight = getForecastValue(forecast, FORECAST_IDX_WAVE_HEIGHT);
    if (waveHeight != null) {
      model.waveHeight = (waveHeight as Numeric).toFloat().format("%.1f");
    }

    model.waveDirection = getForecastValue(forecast, FORECAST_IDX_WAVE_DIRECTION) as Numeric?;
    model.windDirection = getForecastValue(forecast, FORECAST_IDX_WIND_DIRECTION) as Numeric?;
    model.condition = getForecastValue(forecast, FORECAST_IDX_CONDITION) as String?;

    if (forecast[FORECAST_IDX_TIME] == firstHour) {
      var uvIndex = getForecastValue(forecast, FORECAST_IDX_UV_INDEX) as Numeric?;
      if (uvIndex != null) {
        model.uvIndex = Math.round(uvIndex).toNumber();
      }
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
