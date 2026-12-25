using Toybox.Position;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Weather;

import Toybox.Lang;


// Adaptive's sunrise and sunset (design/DESIGN.md §5.5; issue #71): the watch's own, from its last
// known position (Now.location, which needs the Positioning permission), and Weather.getSunrise and
// getSunset, which work them out on the watch for a place and a day, offline. With no position (the
// permission refused, or no fix yet), 06:00 and 18:00.
//
// Cheap at an update: the position is read once an hour, and sunrise and sunset worked out again
// only when the day or the place has changed since. Kept by the face, not the scene, so that a change
// of the settings does not work them out again.
class Daylight {

    // The fallback: sunrise at 06:00, sunset at 18:00, in minutes.
    static const SUNRISE = 360;
    static const DAYLIGHT = 720;
    // How far the place may move, in degrees either way, before sunrise and sunset are worked out
    // again: about 11 km north to south, and a sunrise a few seconds off.
    static const MOVED = 0.1;

    // Sunrise's minute of the day, and the minutes from sunrise to sunset (Hues.adaptive).
    var sunrise as Number = SUNRISE;
    var daylight as Number = DAYLIGHT;
    // The hour (seconds from the epoch over 3600) the position was last read in, -1 before.
    private var _readAt as Number = -1;
    // The day of the month and the place they were worked out for; the place null for the fallback.
    private var _day as Number = -1;
    private var _where as [Float, Float]? = null;
    // Set by the tests (pin), so that the position is never read.
    private var _pinned as Boolean = false;

    // Adaptive's hue at a minute of the day (0 to 1439), in the second `now` (Now.seconds).
    function hueAt(minute as Number, now as Number) as Hues.Hue {
        var hour = now / 3600;
        if (hour != _readAt && !_pinned) {
            _readAt = hour;
            update(Now.location(), Now.today());
        }
        return Hues.adaptive(minute, sunrise, daylight);
    }

    // For the tests: sunrise and daylight as given, the position never read (left out of a release
    // build).
    (:debug)
    function pin(sunrise_ as Number, daylight_ as Number) as Void {
        sunrise = sunrise_;
        daylight = daylight_;
        _pinned = true;
    }

    // Sunrise and sunset for a place in degrees, or null for none, on today (Now.today's weekday,
    // day and month): worked out again only if the day or the place changed.
    function update(where as [Float, Float]?, today as [Number, Number, Number]) as Void {
        if (today[1] == _day && near(where, _where)) {
            return;
        }
        _day = today[1];
        _where = where;
        var span = null;
        if (where != null && (Weather has :getSunrise) && (Weather has :getSunset)) {
            var place = new Position.Location({
                :latitude => where[0], :longitude => where[1], :format => :degrees });
            // Today's noon, so that the day is the watch's, whatever the time zone.
            var noon = Time.today().add(new Time.Duration(12 * 3600));
            try {
                span = spanOf(Weather.getSunrise(place, noon), Weather.getSunset(place, noon), where[0], today[2]);
            } catch (e) {
                // A watch that cannot work them out: the fallback, rather than a stopped face.
                span = null;
            }
        }
        sunrise = span != null ? span[0] : SUNRISE;
        daylight = span != null ? span[1] : DAYLIGHT;
    }

    // Whether two places are the same for sunrise and sunset, null being the same as null alone.
    static function near(a as [Float, Float]?, b as [Float, Float]?) as Boolean {
        if (a == null || b == null) {
            return a == null && b == null;
        }
        return (a[0] - b[0]).abs() < MOVED && (a[1] - b[1]).abs() < MOVED;
    }

    // Sunrise's minute of the day and the minutes of daylight, from the moments Weather gives. With no
    // sunrise or no sunset, the sun is up all day or down all day, at a latitude in degrees and a month
    // (1 to 12): up in the hemisphere's summer half, April to September in the north, October to March
    // in the south, a day with no night [0, 1440]; else a night with no day [0, 0].
    static function spanOf(
        rise as Time.Moment?, set as Time.Moment?, latitude as Float, month as Number
    ) as [Number, Number] {
        if (rise != null && set != null) {
            var from = minuteOf(rise);
            return [from, (minuteOf(set) - from + Hues.MINUTES) % Hues.MINUTES];
        }
        var summer = month >= 4 && month <= 9;
        return [0, (latitude >= 0) == summer ? Hues.MINUTES : 0];
    }

    // A moment's minute of the day on the watch's clock.
    static function minuteOf(moment as Time.Moment) as Number {
        var info = Gregorian.info(moment, Time.FORMAT_SHORT);
        return (info.hour as Number) * 60 + (info.min as Number);
    }

}
