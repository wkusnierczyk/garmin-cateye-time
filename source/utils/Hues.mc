import Toybox.Lang;


// The hues of the one-hue irises (design/DESIGN.md §5.5; issue #71): Amber, Green and Blue, and the
// hues Adaptive and Changing go through, red to pink, Amber their orange. Each has an iris bitmap
// per intensity (tools/make-artwork.py's HUES, in this order), and its colour is the middle of that
// iris's gradient, the Time colour (§4.3) and the always-on eyes' fill (§10).
module Hues {

    enum Hue {
        RED = 0,
        AMBER = 1,
        YELLOW = 2,
        GREEN = 3,
        BLUE = 4,
        VIOLET = 5,
        PINK = 6
    }

    // The middle of each hue's iris: Soft, the first build's for Amber, Green and Blue; Saturated,
    // the owner's round 3 (25 December 2026); and MIP's flat colour, one of its 64, the whole iris
    // there (tools/check-settings.py holds them to make-artwork.py's HUES).
    const SOFT = [0xEE8672, 0xF5B42E, 0xEED64E, 0xA9CF3E, 0x8EC9E8, 0xB093DC, 0xE99AC2] as Array<Number>;
    const SATURATED = [0xFF2020, 0xFF9A00, 0xFFE500, 0x7ED600, 0x1FA8FF, 0x9A2EFF, 0xFF3D9E] as Array<Number>;
    const FLAT = [0xFF0000, 0xFFAA00, 0xFFFF00, 0x55FF00, 0x00AAFF, 0xAA00FF, 0xFF55AA] as Array<Number>;

    // Adaptive's day (§5.5), between the red hours of sunrise and sunset, in seven equal parts.
    const DAY = [AMBER, YELLOW, GREEN, BLUE, GREEN, YELLOW, AMBER] as Array<Hue>;
    // The minutes either side of sunrise and of sunset that are red.
    const TWILIGHT = 60;
    const MINUTES = 1440;

    // Adaptive's hue at a minute of the day, 0 to 1439 (§5.5): violet at night, from an hour after
    // sunset to an hour before sunrise; red for the two hours around sunrise and around sunset; the
    // day between in seven equal parts, orange, yellow, green, blue at midday, green, yellow, orange.
    // sunrise: its minute of the day; daylight: the minutes from sunrise to sunset, 0 for a day the
    // sun does not rise (all violet), 1440 for one it does not set (red only about midnight). Counted
    // from sunrise, so that a night across midnight, or a sunset after it, needs nothing of its own.
    function adaptive(minute as Number, sunrise as Number, daylight as Number) as Hue {
        if (daylight <= 0) {
            return VIOLET;
        }
        var since = (minute - sunrise + 2 * MINUTES) % MINUTES;
        if (since < TWILIGHT || since >= MINUTES - TWILIGHT) {
            return RED;
        }
        if (since >= daylight - TWILIGHT && since < daylight + TWILIGHT) {
            return RED;
        }
        if (since >= daylight + TWILIGHT) {
            return VIOLET;
        }
        // Here TWILIGHT <= since < daylight - TWILIGHT, so the day is longer than its two red hours.
        return DAY[(since - TWILIGHT) * DAY.size() / (daylight - 2 * TWILIGHT)];
    }

    // Changing's hue for a day of the week as Gregorian counts it, 1 Sunday to 7 Saturday (§5.5):
    // Monday red, Tuesday orange, Wednesday yellow, Thursday green, Friday blue, Saturday violet,
    // Sunday pink.
    function weekday(day as Number) as Hue {
        return ((day + 5) % 7) as Hue;
    }

}
