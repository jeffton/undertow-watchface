import Toybox.Lang;
import Toybox.Math;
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
  var battery as Number;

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
    var batteryLevel = Math.round(System.getSystemStats().battery).toNumber();
    self.battery = batteryLevel < 0 ? 0 : batteryLevel > 100 ? 100 : batteryLevel;
    var heartRateNumber = activityInfo.currentHeartRate;
    self.heartRate = heartRateNumber == null ? "--" : heartRateNumber;
  }
}
