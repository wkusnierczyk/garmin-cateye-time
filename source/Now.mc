using Toybox.Activity;
using Toybox.Position;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Weather;

import Toybox.Lang;


// What the face reads from the watch to decide what to draw: the clock, the date, the count of
// seconds the casual blink keeps time by, and whether the display is in always-on. Every such read
// goes through here, so that the capture build can stand a fixed moment in for them (#17), as
// Climber Time's does (wkusnierczyk/garmin-climber-time#7).
//
// A store image needs a given second, so that the same build draws the same frame every time
// (the trail is worked out from the clock's second), and a frame with the eyes open: the
// simulator in a container runs on the real clock, and blinks when it likes. It will not enter
// always-on headlessly either: Display Mode is a menu of its window, which it does not persist
// (playbook, reference/graphics.md). graphics.jungle puts capture/ on the source path, whose
// Now.mc defines these same functions from a frozen moment, and excludes (:live) so that only
// those are compiled. Every other build uses these, and capture/ is on no other build's path: a
// jungle that compiled both would fail with a redefinition rather than ship the frozen clock.
module Now {

    (:live)
    function clockTime() as System.ClockTime {
        return System.getClockTime();
    }

    // Today, in the watch's own time: the weekday (1, Sunday, to 7), the day of the month and the
    // month (1 to 12), as Clock.date takes them.
    (:live)
    function today() as [Number, Number, Number] {
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return [info.day_of_week as Number, info.day as Number, info.month as Number];
    }

    // The watch's last known position, latitude and longitude in degrees, or null for none: for
    // Adaptive's sunrise and sunset (Daylight). Position.getInfo's, which a watch face may read but not
    // ask for (it starts no GPS), else the activity's, else the weather's observation location; each
    // needs the Positioning permission (without it the weather's is null, simulator, 25 December
    // 2026), and with no fix and no weather yet, null. A watch with no fix gives 180 degrees, or 0 and 0: none.
    (:live)
    function location() as [Float, Float]? {
        try {
            var info = Position.getInfo();
            var where = info.accuracy != Position.QUALITY_NOT_AVAILABLE ? info.position : null;
            if (where == null) {
                var activity = Activity.getActivityInfo();
                where = activity != null ? activity.currentLocation : null;
            }
            if (where == null) {
                // The weather's location, from the phone, which the permission also gives.
                var weather = Weather.getCurrentConditions();
                where = weather != null ? weather.observationLocationPosition : null;
            }
            if (where == null) {
                return null;
            }
            var degrees = where.toDegrees();
            var latitude = degrees[0].toFloat();
            var longitude = degrees[1].toFloat();
            if (latitude.abs() > 90 || longitude.abs() > 180 || (latitude == 0.0 && longitude == 0.0)) {
                return null;
            }
            return [latitude, longitude];
        } catch (e) {
            return null;
        }
    }

    // Seconds since the epoch: what the casual blink counts in (CasualBlink.blinks).
    (:live)
    function seconds() as Number {
        return Time.now().value();
    }

    // The always-on scene is drawn unless both signals say awake: the sleep callbacks' flag, and
    // the display's own mode, null where the watch cannot tell it (Face.displayMode). Always-on
    // updates can come before onEnterSleep, and a woken scene drawn then has the burn-in
    // protector shut the screen off (wkusnierczyk/garmin-matrix-time#191).
    (:live)
    function alwaysOn(asleep as Boolean, mode as System.DisplayMode?) as Boolean {
        return asleep || (mode != null && mode != System.DISPLAY_MODE_HIGH_POWER);
    }

}
