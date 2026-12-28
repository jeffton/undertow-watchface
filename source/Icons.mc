import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class IconSlot {
  private var id as ResourceId?;
  private var bitmap as BitmapResource?;

  function get(resource as ResourceId) as BitmapResource {
    if (id != resource || bitmap == null) {
      id = resource;
      bitmap = WatchUi.loadResource(resource) as BitmapResource;
    }
    return bitmap as BitmapResource;
  }
}

class Icons {
  private var hourDigits as Array<BitmapResource?> = new Array<BitmapResource?>[10];
  private var minDigits as Array<BitmapResource?> = new Array<BitmapResource?>[10];
  private var aodHourDigits as Array<BitmapResource?> = new Array<BitmapResource?>[10];
  private var aodMinDigits as Array<BitmapResource?> = new Array<BitmapResource?>[10];
  var stress as IconSlot = new IconSlot();
  var sun as IconSlot = new IconSlot();
  var weather as IconSlot = new IconSlot();
  var sea as IconSlot = new IconSlot();
  var bolt as IconSlot = new IconSlot();
  var alarm as IconSlot = new IconSlot();
  var barometer as IconSlot = new IconSlot();
  var notifActive as IconSlot = new IconSlot();
  var notifAod as IconSlot = new IconSlot();
  var phoneOfflineActive as IconSlot = new IconSlot();
  var phoneOfflineAod as IconSlot = new IconSlot();
  var shoe as IconSlot = new IconSlot();
  var recovery as IconSlot = new IconSlot();
  var star as IconSlot = new IconSlot();

  private const HOUR_IDS as Array<ResourceId> = [
    Rez.Drawables.DigitH0, Rez.Drawables.DigitH1, Rez.Drawables.DigitH2,
    Rez.Drawables.DigitH3, Rez.Drawables.DigitH4, Rez.Drawables.DigitH5,
    Rez.Drawables.DigitH6, Rez.Drawables.DigitH7, Rez.Drawables.DigitH8,
    Rez.Drawables.DigitH9
  ];

  private const MIN_IDS as Array<ResourceId> = [
    Rez.Drawables.DigitM0, Rez.Drawables.DigitM1, Rez.Drawables.DigitM2,
    Rez.Drawables.DigitM3, Rez.Drawables.DigitM4, Rez.Drawables.DigitM5,
    Rez.Drawables.DigitM6, Rez.Drawables.DigitM7, Rez.Drawables.DigitM8,
    Rez.Drawables.DigitM9
  ];

  private const AOD_HOUR_IDS as Array<ResourceId> = [
    Rez.Drawables.DigitAodH0, Rez.Drawables.DigitAodH1, Rez.Drawables.DigitAodH2,
    Rez.Drawables.DigitAodH3, Rez.Drawables.DigitAodH4, Rez.Drawables.DigitAodH5,
    Rez.Drawables.DigitAodH6, Rez.Drawables.DigitAodH7, Rez.Drawables.DigitAodH8,
    Rez.Drawables.DigitAodH9
  ];

  private const AOD_MIN_IDS as Array<ResourceId> = [
    Rez.Drawables.DigitAodM0, Rez.Drawables.DigitAodM1, Rez.Drawables.DigitAodM2,
    Rez.Drawables.DigitAodM3, Rez.Drawables.DigitAodM4, Rez.Drawables.DigitAodM5,
    Rez.Drawables.DigitAodM6, Rez.Drawables.DigitAodM7, Rez.Drawables.DigitAodM8,
    Rez.Drawables.DigitAodM9
  ];

  function hourDigit(digit as Number, dim as Boolean) as BitmapResource {
    var index = digit % 10;
    var cache = dim ? aodHourDigits : hourDigits;
    var ids = dim ? AOD_HOUR_IDS : HOUR_IDS;
    var bitmap = cache[index];
    if (bitmap == null) {
      bitmap = WatchUi.loadResource(ids[index]) as BitmapResource;
      cache[index] = bitmap;
    }
    return bitmap as BitmapResource;
  }

  function minDigit(digit as Number, dim as Boolean) as BitmapResource {
    var index = digit % 10;
    var cache = dim ? aodMinDigits : minDigits;
    var ids = dim ? AOD_MIN_IDS : MIN_IDS;
    var bitmap = cache[index];
    if (bitmap == null) {
      bitmap = WatchUi.loadResource(ids[index]) as BitmapResource;
      cache[index] = bitmap;
    }
    return bitmap as BitmapResource;
  }

  function notifBitmap(dnd as Boolean, dim as Boolean) as BitmapResource {
    if (dim) {
      return notifAod.get(dnd ? Rez.Drawables.NotifDnd : Rez.Drawables.NotifAod);
    }
    return notifActive.get(dnd ? Rez.Drawables.NotifDnd : Rez.Drawables.NotifBubble);
  }

  function phoneOfflineBitmap(dim as Boolean) as BitmapResource {
    if (dim) {
      return phoneOfflineAod.get(Rez.Drawables.PhoneOfflineAod);
    }
    return phoneOfflineActive.get(Rez.Drawables.PhoneOffline);
  }

  function stressBitmap(value as Numeric?) as BitmapResource {
    if (value == null) {
      return stress.get(Rez.Drawables.StressNull);
    }
    if (value <= 25) {
      return stress.get(Rez.Drawables.StressRest);
    }
    if (value <= 50) {
      return stress.get(Rez.Drawables.StressLow);
    }
    if (value <= 75) {
      return stress.get(Rez.Drawables.StressMedium);
    }
    return stress.get(Rez.Drawables.StressHigh);
  }

  function weatherBitmap(condition as String?, daytime as Boolean) as BitmapResource? {
    var id = weatherResource(condition, daytime);
    return id == null ? null : weather.get(id);
  }

  static function weatherResource(condition as String?, daytime as Boolean) as ResourceId? {
    if (condition == null) {
      return null;
    }
    switch (condition) {
      case "clear":
      case "fair":
        return daytime ? Rez.Drawables.WeatherSun : Rez.Drawables.WeatherMoon;
      case "partly cloudy 20":
        return daytime ? Rez.Drawables.WeatherSun20 : Rez.Drawables.WeatherMoon20;
      case "partly cloudy":
      case "partly cloudy 40":
        return daytime ? Rez.Drawables.WeatherSun40 : Rez.Drawables.WeatherMoon40;
      case "partly cloudy 60":
        return daytime ? Rez.Drawables.WeatherSun60 : Rez.Drawables.WeatherMoon60;
      case "partly cloudy 80":
        return daytime ? Rez.Drawables.WeatherSun80 : Rez.Drawables.WeatherMoon80;
      case "heavy clouds":
        return Rez.Drawables.WeatherCloudLow;
      case "high clouds":
        return Rez.Drawables.WeatherCloudHigh;
      case "fog":
        return Rez.Drawables.WeatherFog;
      case "light rain":
      case "rain":
        return Rez.Drawables.WeatherRainLight;
      case "heavy rain":
        return Rez.Drawables.WeatherRain;
      case "snow":
      case "hail":
        return Rez.Drawables.WeatherSnow;
      case "thunder":
        return Rez.Drawables.WeatherThunder;
    }
    return Rez.Drawables.WeatherCloud;
  }

  function boltBitmap(energy as Number?) as BitmapResource {
    if (energy == null) {
      return bolt.get(Rez.Drawables.BoltSlate);
    }
    if (energy <= 15) {
      return bolt.get(Rez.Drawables.BoltCrimson);
    }
    if (energy <= 25) {
      return bolt.get(Rez.Drawables.BoltAmber);
    }
    return bolt.get(Rez.Drawables.BoltCyan);
  }
}
