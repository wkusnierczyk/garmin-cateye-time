import Toybox.Lang;


// The time as the face writes it (design/DESIGN.md §4).
module Clock {

    // H:MM, the hour without a leading zero: 0 to 23, or on a watch set to 12 hours 1 to 12, as
    // System.getDeviceSettings().is24Hour says.
    function text(hour as Number, minute as Number, is24Hour as Boolean) as String {
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%d") + ":" + minute.format("%02d");
    }

}
