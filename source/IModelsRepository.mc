import Toybox.Lang;
import Toybox.Time;

typedef IModelsRepository as interface {
    var lastUpdateTime as UpdateTime;
    var dayModel as DayModel;
    var weatherModel as WeatherModel;
    var sunTimes as SunTimes;
    var minuteModel as MinuteModel;
    var secondModel as SecondModel;

    function forecastTime() as Number;
    function onWeatherUpdated(data as Dictionary) as Void;
    function updateModels() as Boolean;
    function updateModelsPartial() as Boolean;
};
