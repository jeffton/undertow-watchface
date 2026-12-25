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
  var h0 as IconSlot = new IconSlot();
  var h1 as IconSlot = new IconSlot();
  var m0 as IconSlot = new IconSlot();
  var m1 as IconSlot = new IconSlot();
  var stress as IconSlot = new IconSlot();
  var sun as IconSlot = new IconSlot();
  var weather as IconSlot = new IconSlot();
  var sea as IconSlot = new IconSlot();
  var bolt as IconSlot = new IconSlot();
  var alarm as IconSlot = new IconSlot();
  var barometer as IconSlot = new IconSlot();
  var notif as IconSlot = new IconSlot();
  var wingLeft as IconSlot = new IconSlot();
  var wingRight as IconSlot = new IconSlot();
  var pace as IconSlot = new IconSlot();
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

  function hourDigit(slot as IconSlot, digit as Number) as BitmapResource {
    return slot.get(HOUR_IDS[digit % 10]);
  }

  function minDigit(slot as IconSlot, digit as Number) as BitmapResource {
    return slot.get(MIN_IDS[digit % 10]);
  }

  function notifBitmap(connected as Boolean, dim as Boolean) as BitmapResource {
    if (dim) {
      return notif.get(connected ? Rez.Drawables.NotifAod : Rez.Drawables.NotifAodOffline);
    }
    return notif.get(connected ? Rez.Drawables.NotifBubble : Rez.Drawables.NotifOffline);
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

  function weatherBitmap(condition as String?) as BitmapResource? {
    if (condition == null) {
      return null;
    }
    switch (condition) {
      case "fog":
        return weather.get(Rez.Drawables.WeatherFog);
      case "light rain":
      case "rain":
        return weather.get(Rez.Drawables.WeatherRainLight);
      case "heavy rain":
        return weather.get(Rez.Drawables.WeatherRain);
      case "snow":
      case "hail":
        return weather.get(Rez.Drawables.WeatherSnow);
      case "thunder":
        return weather.get(Rez.Drawables.WeatherThunder);
    }
    return null;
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
