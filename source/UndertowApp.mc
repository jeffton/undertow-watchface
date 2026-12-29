import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.System;

(:background)
class UndertowApp extends Application.AppBase {
  var view as UndertowView?;

  function initialize() {
    AppBase.initialize();
    Background.registerForActivityCompletedEvent();
  }

  public function getServiceDelegate() as [System.ServiceDelegate] {
    return [new UndertowBackgroundDelegate()];
  }

  function onBackgroundData(data) {
    if (data instanceof Dictionary && data.hasKey("forecast")) {
      Storage.setValue(WakeSyncService.STORAGE_KEY, data);
      if (self.view != null) {
        self.view.onWeatherUpdated(data);
      }
    }
  }

  function onSettingsChanged() as Void {
    if (self.view != null) {
      self.view.selectLook();
      WatchUi.requestUpdate();
    }
  }

  function onStorageChanged() as Void {
    if (self.view != null) {
      self.view.onStorageChanged();
    }
  }

  function getInitialView() as [Views] or [Views, InputDelegates] {
    if (self.view == null) {
      self.view = new UndertowView();
    }
    return [self.view];
  }
}

function getApp() as UndertowApp {
  return Application.getApp() as UndertowApp;
}
