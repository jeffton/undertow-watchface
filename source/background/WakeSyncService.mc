import Toybox.Time;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Activity;


(:background)
class WakeSyncService {
  static const STORAGE_KEY as String = "weatherV2";

  function onTemporalEvent() as Void {
    var lastData = Storage.getValue(STORAGE_KEY) as Dictionary?;
    var activityService = new ActivityCountService();
    var hasPendingSync = activityService.hasPendingSync();
    if (!shouldSync(requestTime(lastData), hasPendingSync)) {
      Background.exit(null);
      return;
    }

    requestData();
  }

  function onActivityCompleted(activity as {
    :sport as Activity.Sport,
    :subSport as Activity.SubSport
    }) as Void
  {
    var activityService = new ActivityCountService();
    var updated = activityService.onActivityCompleted(activity);
    if (!updated) {
      Background.exit(null);
      return;
    }

    var lastData = Storage.getValue(STORAGE_KEY) as Dictionary?;
    if (!shouldSync(requestTime(lastData), true)) {
      Background.exit(null);
      return;
    }

    requestData();
  }

  static function requestTime(data as Dictionary?) as Number? {
    var time = data == null ? null : data.get("requestTime");
    return time instanceof Number ? time : null;
  }

  function update(lastRequestTime as Number?) as Void {
    var activityService = new ActivityCountService();
    var hasPendingSync = activityService.hasPendingSync();
    if (shouldSync(lastRequestTime, hasPendingSync)) {
      try {
        Background.registerForTemporalEvent(Time.now());
      } catch (e) {
      }
    }
  }

  private function shouldSync(lastRequestTime as Number?, hasPendingSync as Boolean) as Boolean {
    return System.getDeviceSettings().phoneConnected &&
      (hasPendingSync || lastRequestTime == null || Time.now().value() - lastRequestTime > 1140);
  }

  function requestData() as Void {
    var lastWorkout = new ActivityCountService().readLastWorkout();
    var body = getBody(lastWorkout);

    var headers = {
      "x-api-key" => WakeServiceSettings.API_KEY,
      "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
    };

    var options = {
      :method => Communications.HTTP_REQUEST_METHOD_POST,
      :headers => headers
    };

    Communications.makeWebRequest(
        WakeServiceSettings.URL,
        body,
        options,
        method(:onResponse)
    );
  }

  function getBody(lastWorkout as Number) as Dictionary {
    return {
      "format" => "compact",
      "hours" => 48,
      "awake" => 1,
      "lastWorkout" => workoutTimestamp(lastWorkout)
    };
  }

  (:debug)
  private function workoutTimestamp(lastWorkout as Number) as Number {
    return 0;
  }

  (:release)
  private function workoutTimestamp(lastWorkout as Number) as Number {
    return lastWorkout;
  }

  function onResponse(
    responseCode as Number,
    data as Null or Dictionary or String or PersistedContent.Iterator) as Void
  {
    if (data instanceof Dictionary && data.hasKey("forecast")) {
      new ActivityCountService().clearPendingSync();
      Background.exit(data);
    } else {
      Background.exit(null);
    }
  }
}
