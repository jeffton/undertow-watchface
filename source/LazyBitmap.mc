import Toybox.Lang;
import Toybox.WatchUi;

class LazyBitmap {
  private var currentId as ResourceId?;
  private var bitmap as BitmapResource?;

  function getBitmap(resourceId as ResourceId) as BitmapResource {
    if (currentId != resourceId) {
      bitmap = WatchUi.loadResource(resourceId) as BitmapResource;
      currentId = resourceId;
    }
    return bitmap as BitmapResource;
  }
}