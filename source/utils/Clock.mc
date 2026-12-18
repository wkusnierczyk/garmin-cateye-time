import Toybox.Lang;


// The time as the face writes it (design/DESIGN.md §4, and §10 for always-on).
module Clock {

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
