using Toybox.Math;
using Toybox.Position;
using Toybox.System;
using Toybox.Time;
using Toybox.Weather;

import Toybox.Lang;


// Adaptive's sunrise and sunset (design/DESIGN.md §5.5; issue #71): the watch's own, from its last
// known position (Now.location, which needs the Positioning permission, accepted at install), and
// Weather.getSunrise and getSunset, which work them out on the watch for a place and a day, offline.
// With no position yet (no fix, no weather location), 06:00 and 18:00.
//
// Cheap at an update: the position is read once an hour, or every RETRY seconds while there is none;
// sunrise and sunset, as moments, are worked
// out again only when the date or the place changes, and turned into minutes of the watch's clock
// again only when those or the clock's offset from UTC (a time zone, a summer time) change. Kept by
// the face, not the scene, so that a change of the settings does not work them out again.
class Daylight {

    // The fallback: sunrise at 06:00, sunset at 18:00, in minutes.
    static const SUNRISE = 360;
    static const DAYLIGHT = 720;
    // How far the place may move, in degrees either way, before sunrise and sunset are worked out
    // again: about 11 km north to south, and a sunrise a few seconds off.
    static const MOVED = 0.1;
    static const DAY = 86400;
    // Seconds between reads of the position: while there is one, and while there is none yet.
    static const READ = 3600;
    static const RETRY = 300;
    // The sun's declination through the year (polarDay), from the March equinox of 2000, 20 March
    // 07:35 UTC, in days from the epoch, over the tropical year: within a day or so of the true one.
    static const EQUINOX = 11036.32;
    static const YEAR = 365.2422;
    static const TILT = 23.44;
    // The sun's altitude at sunrise and sunset, for refraction and its disc, in degrees.
    static const HORIZON = -0.833;

    // Sunrise's minute of the day, and the minutes from sunrise to sunset (Hues.adaptive).
    var sunrise as Number = SUNRISE;
    var daylight as Number = DAYLIGHT;
    // When the position is next read, in seconds from the epoch (0, at once, before the first), and
    // the position read last.
    private var _readNext as Number = 0;
    private var _here as [Float, Float]? = null;
    // The date (days from the epoch on the watch's clock) and the place the moments were worked out
    // for, the place null for the fallback; the moments, null for none that day; and whether the watch
    // could not work them out (no Weather.getSunrise, or it threw), which takes the fallback too.
    private var _day as Number = -1;
    private var _where as [Float, Float]? = null;
    private var _rise as Time.Moment? = null;
    private var _set as Time.Moment? = null;
    private var _failed as Boolean = false;
    // The clock's offset from UTC, in seconds, the minutes were worked out with; null before.
    private var _offset as Number? = null;
    // Set by the tests (pin), so that nothing is read or worked out.
    private var _pinned as Boolean = false;

    // Adaptive's hue at the clock's time, in the second `now` (Now.seconds).
    function hueAt(clock as System.ClockTime, now as Number) as Hues.Hue {
        if (!_pinned) {
            if (due(now, _readNext)) {
                _here = Now.location();
                _readNext = now + (_here == null ? RETRY : READ);
                if (_failed) {
                    // The watch could not work them out: try again, at most this often.
                    _day = -1;
                }
            }
            update(_here, now, clock.timeZoneOffset);
        }
        return Hues.adaptive(clock.hour * 60 + clock.min, sunrise, daylight);
    }

    // Whether the position is due to be read, in the second `now`, when the next read was set for
    // `next`: at or after it, or at once if it lies further ahead than a read ever waits, which
    // only a clock set back can make (the clock is the watch's, which its user can change).
    static function due(now as Number, next as Number) as Boolean {
        return now >= next || next - now > READ;
    }

    // For the tests: sunrise and daylight as given, nothing read (left out of a release build).
    (:debug)
    function pin(sunrise_ as Number, daylight_ as Number) as Void {
        sunrise = sunrise_;
        daylight = daylight_;
        _pinned = true;
    }

    // Sunrise and daylight for a place in degrees, or null for none, in the second `now`, on a clock
    // `offset` seconds from UTC: the moments worked out again if the date or the place changed, the
    // minutes again if those or the offset did.
    function update(where as [Float, Float]?, now as Number, offset as Number) as Void {
        var day = (now + offset) / DAY;
        var moved = day != _day || !near(where, _where);
        if (moved) {
            _day = day;
            _where = where;
            _rise = null;
            _set = null;
            _failed = false;
            if (where != null) {
                // A watch that cannot work them out: the fallback, rather than a stopped face, and no
                // second try until the date or the place changes, or the next read of the position.
                _failed = true;
                if ((Weather has :getSunrise) && (Weather has :getSunset)) {
                    var place = new Position.Location({
                        :latitude => where[0], :longitude => where[1], :format => :degrees });
                    // The date's noon on the watch's clock, so that the day is the watch's.
                    var noon = new Time.Moment(day * DAY + DAY / 2 - offset);
                    try {
                        _rise = Weather.getSunrise(place, noon);
                        _set = Weather.getSunset(place, noon);
                        _failed = false;
                    } catch (e) {
                        _rise = null;
                        _set = null;
                    }
                }
            }
        }
        if (moved || offset != _offset) {
            _offset = offset;
            var place = _where;
            var span = place == null || _failed ? [SUNRISE, DAYLIGHT] : spanOf(_rise, _set, place[0], day, offset);
            sunrise = span[0];
            daylight = span[1];
        }
    }

    // Whether two places are the same for sunrise and sunset, null being the same as null alone.
    static function near(a as [Float, Float]?, b as [Float, Float]?) as Boolean {
        if (a == null || b == null) {
            return a == null && b == null;
        }
        return (a[0] - b[0]).abs() < MOVED && (a[1] - b[1]).abs() < MOVED;
    }

    // Sunrise's minute of the day and the minutes of daylight, on a clock `offset` seconds from UTC,
    // from the moments Weather gives for a date (days from the epoch on that clock) at a latitude in
    // degrees. A day with a sunrise and no sunset runs to midnight; one with a sunset and no sunrise
    // from midnight. With neither, the sun is up all day (a day with no night, [0, 1440]) or down all
    // day ([0, 0]), as its altitude at noon has it (polarDay).
    static function spanOf(
        rise as Time.Moment?, set as Time.Moment?, latitude as Float, day as Number, offset as Number
    ) as [Number, Number] {
        if (rise != null && set != null) {
            var from = minuteOf(rise, offset);
            return [from, (minuteOf(set, offset) - from + Hues.MINUTES) % Hues.MINUTES];
        }
        if (rise != null) {
            var from = minuteOf(rise, offset);
            return [from, Hues.MINUTES - from];
        }
        if (set != null) {
            return [0, minuteOf(set, offset)];
        }
        return [0, polarDay(latitude, day) ? Hues.MINUTES : 0];
    }

    // Whether the sun stays up all day at a latitude in degrees on a date (days from the epoch), by
    // its altitude at noon: 90 degrees less the latitude's distance from the sun's declination.
    static function polarDay(latitude as Float, day as Number) as Boolean {
        var declination = TILT * Math.sin(2 * Math.PI * (day + 0.5 - EQUINOX) / YEAR);
        return 90 - (latitude - declination).abs() > HORIZON;
    }

    // A moment's minute of the day on a clock `offset` seconds from UTC.
    static function minuteOf(moment as Time.Moment, offset as Number) as Number {
        var seconds = (moment.value() + offset) % DAY;
        return (seconds < 0 ? seconds + DAY : seconds) / 60;
    }

}
