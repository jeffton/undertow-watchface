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
        self.dayModel.date = "ONS 14";
        self.dayModel.weekday = 3;

        self.weatherModel = new WeatherModel();
        self.weatherModel.seaTemperature = "8°";
        self.weatherModel.temperature = "10°";
        self.weatherModel.windSpeed = "8";
        self.weatherModel.windSpeedValue = 8;
        self.weatherModel.windDirection = 20;
        self.weatherModel.condition = "fog";
        self.weatherModel.waveHeight = "0.6";
        self.weatherModel.waveDirection = 60;
        self.weatherModel.uvIndex = 10;
        self.weatherModel.cloudForecast = demoCloudForecast();

        self.weatherModel.sun = new SunModel(55.68, 12.57);
        self.sunTimes = new SunTimes(new Time.Moment(DEMO_DAY_UTC), self.weatherModel.sun);

        self.secondModel = new SecondModel(self.lastUpdateTime);
        self.secondModel.alarm = true;
        self.secondModel.heartRate = 67;
        self.secondModel.notificationCount = 2;
        self.secondModel.isPhoneConnected = true;
        self.secondModel.doNotDisturb = false;
        self.secondModel.battery = 50;

        self.minuteModel = new MinuteModel(self.lastUpdateTime.today);
        self.minuteModel.hasWorkoutToday = true;
        self.minuteModel.bodyBattery = 88;
        self.minuteModel.stress = 33;
        self.minuteModel.recoveryTime = 17;
        self.minuteModel.activeMinutes = new DailyWeekly(50, 150, 300);
        self.minuteModel.steps = new DailyWeekly(24000, 24000, 10000);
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
            [10, 60, 45], [5, 50, 20], [0, 30, 0], [15, 15, 0],
            [25, 0, 0], [40, 0, 0], [35, 10, 0], [20, 15, 0],
            [10, 20, 5], [25, 35, 15], [45, 55, 30], [65, 75, 60],
            [85, 90, 80], [70, 80, 65], [50, 55, 35], [30, 30, 15],
            [20, 20, 5], [15, 10, 0], [25, 20, 10], [40, 35, 20],
            [60, 50, 35], [80, 65, 50], [90, 80, 75], [85, 70, 60],
            [60, 50, 40], [35, 30, 15], [20, 15, 0], [10, 10, 0],
            [0, 5, 0], [15, 10, 0], [30, 20, 5], [45, 35, 15],
            [55, 45, 25], [70, 60, 40], [85, 75, 65], [90, 85, 80],
            [75, 65, 55], [50, 40, 25], [30, 20, 10], [15, 10, 0]
        ];
        var rain = [0, 20, 44, 64, 76, 56, 40, 20, 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 16, 36, 48, 28, 12, 0, 0, 0, 0, 0, 0, 15, 30, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 18, 35, 42, 24, 10, 0, 0];
        var rainAmount = [0.0, 0.2, 0.9, 2.6, 3.4, 1.4, 0.8, 0.3, 0.2, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 1.1, 2.4, 0.7, 0.2, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 1.0, 0.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 1.2, 2.3, 0.6, 0.2, 0.0, 0.0];
        var windSpeed = [
            5.0, 6.2, 7.8, 9.5, 11.4, 13.2, 14.0, 12.6,
            10.4, 8.2, 6.5, 4.8, 3.4, 2.5, 2.0, 2.2,
            3.0, 4.2, 5.5, 6.8, 7.6, 8.5, 7.4, 6.0,
            5.2, 4.4, 3.8, 5.0, 6.8, 8.8, 11.0, 13.6,
            16.2, 14.8, 12.0, 9.2, 7.0, 5.4, 4.0, 3.2,
            2.6, 3.5, 5.2, 7.4, 9.0, 8.0, 6.4, 5.0
        ];
        var windDirection = [
             20,  45,  85, 140, 205, 245, 270, 290,
            305, 320, 335, 350,   5,  25,  45,  65,
             90, 130, 175, 210, 235, 250, 260, 255,
            245, 230, 215, 200, 210, 225, 245, 265,
            280, 295, 310, 325, 340, 355,  15,  35,
             55,  80, 115, 155, 195, 225, 240, 235
        ];
        var hours = new Array<Array<Numeric?>>[covers.size()];
        for (var i = 0; i < covers.size(); i++) {
            var layers = covers[i];
            var row = new Array<Numeric?>[CloudForecast.RAIN_AMOUNT_INDEX + 1];
            row[0] = firstHour + i * CloudForecast.SECONDS_PER_HOUR;
            row[CloudForecast.WIND_SPEED_INDEX] = windSpeed[i];
            row[CloudForecast.WIND_DIRECTION_INDEX] = windDirection[i];
            row[CloudForecast.ROW_INDEX] = (layers[0] << 16) | (layers[1] << 8) | layers[2];
            row[CloudForecast.RAIN_INDEX] = rain[i];
            row[CloudForecast.RAIN_AMOUNT_INDEX] = rainAmount[i];
            hours[i] = row;
        }
        return new CloudForecast(hours);
    }

    function onWeatherUpdated(data as Dictionary) as Void {}

    function onStorageChanged() as Void {}

    function updateModels() as Number {
        return forecastTime();
    }
}
