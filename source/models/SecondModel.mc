import Toybox.Lang;
import Toybox.System;
import Toybox.Activity;

class SecondModel {

  var clockTime as ClockTime;

  var seconds as String;
  var heartRate as Number or String;
  var notificationCount as Number;
  var isPhoneConnected as Boolean;
  var doNotDisturb as Boolean;
  var alarm as Boolean;

  function initialize(updateTime as UpdateTime) {
    self.clockTime = updateTime.clockTime;
    var deviceSettings = System.getDeviceSettings();
    var activityInfo = Activity.getActivityInfo();

    self.seconds = clockTime.sec.format("%02d");
    self.isPhoneConnected = deviceSettings.phoneConnected;
    self.doNotDisturb = deviceSettings.doNotDisturb;
    self.alarm = deviceSettings.alarmCount > 0;
    self.notificationCount = deviceSettings.notificationCount;
    if (notificationCount > 99) {
      notificationCount = 99;
    }
    var heartRateNumber = activityInfo.currentHeartRate;
    self.heartRate = heartRateNumber == null ? "--" : heartRateNumber;
  }
}
