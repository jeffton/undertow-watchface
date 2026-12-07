import Toybox.Lang;
import Toybox.WatchUi;

class Bitmaps {
  var heart as LazyBitmap = new LazyBitmap();
  var weather as LazyBitmap = new LazyBitmap();
  var overlay as LazyBitmap = new LazyBitmap();

  private var fixed as Dictionary<ResourceId, BitmapResource> = {};

  function getBitmap(resourceId as ResourceId) as BitmapResource {
    var bitmap = fixed[resourceId];
    if (bitmap == null) {
      bitmap = WatchUi.loadResource(resourceId) as BitmapResource;
      fixed[resourceId] = bitmap;
    }
    return bitmap;
  }
}
