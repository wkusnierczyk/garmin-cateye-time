import Toybox.Lang;


// The time as the face writes it (design/DESIGN.md §4, and §10 for always-on), and the date (§4.5).
module Clock {

    // The date's words, in English whatever the watch's language (owner, 19 December 2026, issue
    // #24): the weekdays from Sunday, as Gregorian's day_of_week counts them from 1, and the months.
    // tools/make-artwork.py draws the Date font with their characters alone (DATE_WORDS).
    const WEEKDAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] as Array<String>;
    const MONTHS = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ] as Array<String>;

    // The date as the face writes it, Sat 19 Dec: the weekday, the day of the month without a
    // leading zero, the month. weekday counts from 1, Sunday, to 7, Saturday, and month from 1,
    // January, as Gregorian.info has them in Time.FORMAT_SHORT.
    function date(weekday as Number, day as Number, month as Number) as String {
        return WEEKDAYS[weekday - 1] + " " + day.format("%d") + " " + MONTHS[month - 1];
    }

    // H:MM, the hour without a leading zero: 0 to 23, or on a watch set to 12 hours 1 to 12, as
    // System.getDeviceSettings().is24Hour says.
    function text(hour as Number, minute as Number, is24Hour as Boolean) as String {
        return shownHour(hour, is24Hour).format("%d") + ":" + minute.format("%02d");
    }

    // The always-on hour, always two digits: 00 to 23, or on 12 hours 01 to 12.
    function stackedHour(hour as Number, is24Hour as Boolean) as String {
        return shownHour(hour, is24Hour).format("%02d");
    }

    // The hour of the day, 0 to 23, as the watch shows it: as it is on 24 hours; on 12, 1 to 12,
    // midnight and noon 12.
    function shownHour(hour as Number, is24Hour as Boolean) as Number {
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour;
    }

}
