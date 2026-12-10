import Toybox.Lang;
import Toybox.Time;

(:debug)
class DemoModelsRepository {
    var lastUpdateTime as UpdateTime;
    var dayModel as DayModel;
    var weatherModel as WeatherModel;
    var sunTimes as SunTimes;
    var minuteModel as MinuteModel;
    var secondModel as SecondModel;
    const DEMO_DAY_UTC as Number = 1791936000;
    const DEMO_OFFSET as Number = 0;
    var demoHour as Number;
    var demoMinute as Number;
    var demoSecond as Number;

    function initialize() {
        self.demoHour = 10;
        self.demoMinute = 10;
        self.demoSecond = 42;
        self.lastUpdateTime = new UpdateTime();
        self.lastUpdateTime.clockTime.hour = self.demoHour;
        self.lastUpdateTime.clockTime.min = self.demoMinute;
        self.lastUpdateTime.clockTime.sec = self.demoSecond;
        self.dayModel = new DayModel(self.lastUpdateTime);
        self.dayModel.hasWorkoutToday = true;
        self.dayModel.date = "ONS 14";
        self.dayModel.alarm = true;
        self.dayModel.weekday = 3;

        self.weatherModel = new WeatherModel();
        self.weatherModel.seaTemperature = "14°";
        self.weatherModel.temperature = "20°";
        self.weatherModel.windSpeed = "5";
        self.weatherModel.windDirection = 20;
        self.weatherModel.condition = "partly cloudy 40";
        self.weatherModel.waveHeight = "0.3";
        self.weatherModel.waveDirection = 60;
        self.weatherModel.uvIndex = 3;
        self.weatherModel.precipitation = 88;
        self.weatherModel.cloudForecast = demoCloudForecast();

        self.weatherModel.sun = new SunModel(55.68, 12.57);
        self.sunTimes = new SunTimes(new Time.Moment(DEMO_DAY_UTC), self.weatherModel.sun);

        self.secondModel = new SecondModel(self.lastUpdateTime);
        self.secondModel.heartRate = 67;
        self.secondModel.notificationCount = 2;
        self.secondModel.isPhoneConnected = true;
        self.secondModel.doNotDisturb = false;

        self.minuteModel = new MinuteModel(self.lastUpdateTime);
        self.minuteModel.bodyBattery = 88;
        self.minuteModel.battery = 88;
        self.minuteModel.stress = 33;
        self.minuteModel.recoveryTime = 17;
        self.minuteModel.activeMinutes = new DailyWeekly(50, 150, 300);
        self.minuteModel.steps = new DailyWeekly(8000, 8000, 10000);
        self.minuteModel.altitude = "2200m";
        self.minuteModel.pressure = 1030.0;
        self.minuteModel.seaLevelPressure = 1030.0;
    }

    function forecastTime() as Number {
        return DEMO_DAY_UTC + self.demoHour * 3600 + self.demoMinute * 60 + self.demoSecond - DEMO_OFFSET;
    }

    private function demoCloudForecast() as CloudForecast {
        var time = forecastTime();
        var firstHour = time - time % CloudForecast.SECONDS_PER_HOUR;
        var covers = [
            [80, 10, 5], [95, 10, 20], [100, 30, 50], [70, 50, 85],
            [75, 65, 100], [50, 85, 100], [30, 100, 90], [20, 85, 70],
            [10, 60, 45], [5, 65, 25], [0, 40, 0], [15, 20, 0],
            [0, 20, 0], [15, 25, 0], [30, 45, 10], [50, 25, 20],
            [65, 10, 25], [70, 5, 45], [70, 5, 75], [65, 25, 100],
            [50, 45, 90], [35, 40, 65], [25, 35, 45], [15, 25, 15]
        ];
        var hours = new Array<Array<Number?>>[CloudForecast.HOURS];
        for (var i = 0; i < covers.size(); i++) {
            var layers = covers[i];
            var row = new Array<Number?>[CloudForecast.ROW_INDEX + 1];
            row[0] = firstHour + i * CloudForecast.SECONDS_PER_HOUR;
            row[CloudForecast.ROW_INDEX] = (layers[0] << 16) | (layers[1] << 8) | layers[2];
            hours[i] = row;
        }
        return new CloudForecast(hours);
    }

    function onWeatherUpdated(data as Dictionary) as Void {}

    function updateModels() as Boolean {
        return false;
    }
    
    function updateModelsPartial() as Boolean {
        return false;
    }
}
