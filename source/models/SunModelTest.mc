import Toybox.Lang;
import Toybox.Test;

(:test)
function testSeasonalSunHeightAndSunrise(logger as Test.Logger) as Boolean {
    var sun = new SunModel(55.68, 12.57);
    var summerNoon = 1782040200;
    var winterNoon = 1797851160;
    Test.assert((sun.elevation(summerNoon) - 57.76).abs() < 0.1);
    Test.assert((sun.height(summerNoon) - 1.0).abs() < 0.01);
    Test.assert((sun.elevation(winterNoon) - 10.88).abs() < 0.1);
    Test.assert(sun.height(winterNoon) > 0.19 && sun.height(winterNoon) < 0.21);
    Test.assert(sun.height(1782008100) < 0 && sun.height(1782009900) > 0);
    return true;
}

(:test)
function testSunFollowsUtcAndLocalLongitude(logger as Test.Logger) as Boolean {
    var sun = new SunModel(55.68, 12.57);
    var furtherWest = new SunModel(55.68, -47.43);
    var winterNoon = 1797851160;
    Test.assert((sun.elevation(winterNoon) - furtherWest.elevation(winterNoon + 14400)).abs() < 0.05);
    Test.assert((sun.elevation(1797811140) - sun.elevation(1797811260)).abs() < 0.3);
    Test.assert((sun.elevation(1774745700) - sun.elevation(1774746300)).abs() < 2.0);

    var polar = new SunModel(78.0, 15.0);
    Test.assert(polar.height(1782008100) > 0);
    Test.assert(polar.height(winterNoon) < 0);
    return true;
}
