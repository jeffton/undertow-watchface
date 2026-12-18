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

  function initialize(updateTime as UpdateTime) {
    self.clockTime = updateTime.clockTime;
    var deviceSettings = System.getDeviceSettings();
    var activityInfo = Activity.getActivityInfo();

    self.seconds = clockTime.sec.format("%02d");
    self.isPhoneConnected = deviceSettings.phoneConnected;
    self.doNotDisturb = deviceSettings.doNotDisturb;
    self.notificationCount = deviceSettings.notificationCount;
    if (notificationCount > 99) {
      notificationCount = 99;
    }
    var heartRateNumber = activityInfo.currentHeartRate;
    self.heartRate = heartRateNumber == null ? "--" : heartRateNumber;
  }

  function notificationsChanged(previous as SecondModel) as Boolean {
    return isPhoneConnected != previous.isPhoneConnected ||
      doNotDisturb != previous.doNotDisturb ||
      (!doNotDisturb && notificationCount != previous.notificationCount);
  }
}
