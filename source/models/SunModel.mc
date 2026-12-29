import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;

class SunModel {
  const HORIZON as Float = -0.833;
  const SOLSTICE_DECLINATION as Float = 23.44;
  const J2000 as Number = 946728000;

  private var latitudeDegrees as Float;
  private var latitudeSin as Float;
  private var latitudeCos as Float;
  private var longitudeDegrees as Float;
  private var midsummerRange as Float;

  function initialize(latitude as Float, longitude as Float) {
    var lat = Math.toRadians(latitude);
    self.latitudeDegrees = latitude;
    self.latitudeSin = Math.sin(lat);
    self.latitudeCos = Math.cos(lat);
    self.longitudeDegrees = longitude;
    self.midsummerRange = 90.0 - (latitude.abs() - SOLSTICE_DECLINATION).abs() - HORIZON;
  }

  function samePosition(other as SunModel?) as Boolean {
    return other != null && other.isAt(latitudeDegrees, longitudeDegrees);
  }

  function isAt(latitude as Float, longitude as Float) as Boolean {
    return latitudeDegrees == latitude && longitudeDegrees == longitude;
  }

  function location() as Position.Location {
    return new Position.Location({
      :latitude => self.latitudeDegrees,
      :longitude => self.longitudeDegrees,
      :format => :degrees
    });
  }

  function height(timestamp as Number) as Float {
    return (elevation(timestamp) - HORIZON) / self.midsummerRange;
  }

  function elevation(timestamp as Number) as Float {
    var t = (timestamp - J2000) / 3155760000.0;
    var l = normalizeDegrees(280.46646 + t * (36000.76983 + 0.0003032 * t));
    var m = Math.toRadians(normalizeDegrees(357.52911 + t * (35999.05029 - 0.0001537 * t)));
    var sinM = Math.sin(m);
    var sin2M = Math.sin(2.0 * m);
    var center = sinM * (1.914602 - t * (0.004817 + 0.000014 * t))
      + sin2M * (0.019993 - 0.000101 * t)
      + Math.sin(3.0 * m) * 0.000289;
    var omega = Math.toRadians(125.04 - 1934.136 * t);
    var lambda = Math.toRadians(l + center - 0.00569 - 0.00478 * Math.sin(omega));

    var obliquity = 23.0 + (26.0 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60.0) / 60.0;
    var epsilon = Math.toRadians(obliquity + 0.00256 * Math.cos(omega));
    var declination = Math.asin(Math.sin(epsilon) * Math.sin(lambda));
    var eccentricity = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);

    var tangent = Math.tan(epsilon / 2.0);
    var y = tangent * tangent;
    var lRad = Math.toRadians(l);
    var equation = 4.0 * Math.toDegrees(
      y * Math.sin(2.0 * lRad) - 2.0 * eccentricity * sinM
      + 4.0 * eccentricity * y * sinM * Math.cos(2.0 * lRad)
      - 0.5 * y * y * Math.sin(4.0 * lRad)
      - 1.25 * eccentricity * eccentricity * sin2M
    );
    var utcMinutes = (timestamp % 86400) / 60.0;
    var solarAngle = Math.toRadians((utcMinutes + equation) / 4.0 + self.longitudeDegrees - 180.0);
    var sinElevation = self.latitudeSin * Math.sin(declination)
      + self.latitudeCos * Math.cos(declination) * Math.cos(solarAngle);
    var bounded = sinElevation > 1.0 ? 1.0 : (sinElevation < -1.0 ? -1.0 : sinElevation);
    return Math.toDegrees(Math.asin(bounded));
  }

  private function normalizeDegrees(value as Float) as Float {
    return value - Math.floor(value / 360.0) * 360.0;
  }
}
