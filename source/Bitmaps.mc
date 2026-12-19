import Toybox.Lang;
import Toybox.WatchUi;

class Bitmaps {
  var heart as LazyBitmap = new LazyBitmap();
  var weather as LazyBitmap = new LazyBitmap();
  var overlay as LazyBitmap = new LazyBitmap();
  var notification as LazyBitmap = new LazyBitmap();

  enum FixedIcon {
    STEPS,
    MINUTES_LINEAR_GREY,
    MINUTES_LINEAR_BACKGROUND,
    STAR_TINY,
    ACTIVE_LEFT,
    ACTIVE_RIGHT,
    CHECK,
    ALARM,
    UMBRELLA,
    BATTERY,
    BAROMETER,
    UV,
    WAVES,
    MOUNTAINS,
    FIXED_COUNT
  }

  private var fixed as Array<BitmapResource?> = new Array<BitmapResource?>[FIXED_COUNT];

  function getBitmap(icon as FixedIcon, resourceId as ResourceId) as BitmapResource {
    var bitmap = fixed[icon];
    if (bitmap == null) {
      bitmap = WatchUi.loadResource(resourceId) as BitmapResource;
      fixed[icon] = bitmap;
    }
    return bitmap;
  }
}
