import Toybox.Lang;
import Toybox.Time;

typedef IModelsRepository as interface {
    var dayModel as DayModel;
    var weatherModel as WeatherModel;
    var sunTimes as SunTimes;
    var minuteModel as MinuteModel;
    var secondModel as SecondModel;

    function onWeatherUpdated(data as Dictionary) as Void;
    function onStorageChanged() as Void;
    function updateModels() as Number;
};
