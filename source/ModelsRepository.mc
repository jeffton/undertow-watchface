import Toybox.Time;
import Toybox.Lang;
class ModelsRepository {
    var lastUpdateTime as UpdateTime;
    var dayModel as DayModel;
    var weatherRepository as WeatherRepository;
    var weatherModel as WeatherModel;
    private var weatherHour as Number;
    var sunTimes as SunTimes;
    var minuteModel as MinuteModel;
    var secondModel as SecondModel;

    function initialize() {
        self.lastUpdateTime = new UpdateTime();
        self.dayModel = new DayModel(lastUpdateTime);
        self.weatherRepository = new WeatherRepository();
        self.weatherRepository.update();
        var now = forecastTime();
        self.weatherHour = now / CloudForecast.SECONDS_PER_HOUR;
        self.weatherModel = self.weatherRepository.getWeatherModel(now);
        self.sunTimes = new SunTimes(self.lastUpdateTime.today, self.weatherModel.sun);
        self.secondModel = new SecondModel(lastUpdateTime);
        self.minuteModel = new MinuteModel(lastUpdateTime);
    }

    function forecastTime() as Number {
        return Time.now().value();
    }

    function onWeatherUpdated(data as Dictionary) as Void {
        self.weatherRepository.onWeatherUpdated(data);
        refreshWeather(forecastTime());
        self.sunTimes = new SunTimes(Time.today(), self.weatherModel.sun);
    }

    private function refreshWeather(now as Number) as Void {
        self.weatherHour = now / CloudForecast.SECONDS_PER_HOUR;
        self.weatherModel = self.weatherRepository.getWeatherModel(now);
    }

    function updateModels() as Boolean {
        var now = forecastTime();
        if (now / CloudForecast.SECONDS_PER_HOUR != self.weatherHour) {
            refreshWeather(now);
        }

        var updateTime = new UpdateTime();
        var diff = updateTime.compare(lastUpdateTime);
        lastUpdateTime = updateTime;

        switch (diff) {
        case UpdateTime.DAY:
            self.dayModel = new DayModel(updateTime);
            self.sunTimes = new SunTimes(updateTime.today, self.weatherModel.sun);
        case UpdateTime.TEN_MINUTES:
            self.weatherRepository.update();
        case UpdateTime.MINUTE:
            self.minuteModel = new MinuteModel(updateTime);
        case UpdateTime.SECOND:
            self.secondModel = new SecondModel(updateTime);
            return true;
        default:
            return false;
        }
    }

    function updateModelsPartial() as Boolean {
        var updateTime = new UpdateTime();
        if (self.secondModel.clockTime.sec != updateTime.clockTime.sec) {
            self.secondModel = new SecondModel(updateTime);
            return true;
        } else {
            return false;
        }
    }
}
