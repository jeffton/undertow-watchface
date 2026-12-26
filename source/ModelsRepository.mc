import Toybox.Time;
import Toybox.Lang;

class ModelsRepository {
    private var updateTime as UpdateTime;
    var dayModel as DayModel;
    private var weatherRepository as WeatherRepository;
    var weatherModel as WeatherModel;
    private var weatherHour as Number;
    var sunTimes as SunTimes;
    var minuteModel as MinuteModel;
    var secondModel as SecondModel;

    function initialize() {
        self.updateTime = new UpdateTime();
        self.dayModel = new DayModel(updateTime);
        self.weatherRepository = new WeatherRepository();
        var now = forecastTime();
        self.weatherHour = now / CloudForecast.SECONDS_PER_HOUR;
        self.weatherModel = self.weatherRepository.getWeatherModel(now);
        self.weatherRepository.update();
        self.sunTimes = new SunTimes(updateTime.today, self.weatherModel.sun);
        self.secondModel = new SecondModel(updateTime);
        self.minuteModel = new MinuteModel(updateTime.today);
    }

    private function forecastTime() as Number {
        return Time.now().value();
    }

    function onWeatherUpdated(data as Dictionary) as Void {
        var now = forecastTime();
        self.weatherHour = now / CloudForecast.SECONDS_PER_HOUR;
        self.weatherModel = self.weatherRepository.parse(data, now);
        self.sunTimes = new SunTimes(Time.today(), self.weatherModel.sun);
    }

    function onStorageChanged() as Void {
        self.minuteModel = new MinuteModel(Time.today());
    }

    function updateModels() as Number {
        var now = forecastTime();
        var hour = now / CloudForecast.SECONDS_PER_HOUR;
        if (hour != self.weatherHour) {
            self.weatherHour = hour;
            self.weatherModel = self.weatherRepository.getWeatherModel(now);
        }

        switch (updateTime.advance()) {
        case UpdateTime.DAY:
            self.dayModel = new DayModel(updateTime);
            self.sunTimes = new SunTimes(updateTime.today, self.weatherModel.sun);
        case UpdateTime.TEN_MINUTES:
            self.weatherRepository.update();
        case UpdateTime.MINUTE:
            self.minuteModel = new MinuteModel(updateTime.today);
        case UpdateTime.SECOND:
            self.secondModel = new SecondModel(updateTime);
        }
        return now;
    }
}
