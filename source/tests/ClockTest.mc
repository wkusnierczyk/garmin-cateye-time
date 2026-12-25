using Toybox.Test;

import Toybox.Lang;


(:test)
class ClockTest {

    // The hour without a leading zero, the minutes with one.
    (:test)
    static function on24HoursTheHourRunsFromNought(logger as Test.Logger) as Boolean {
        Test.assertEqual(Clock.text(0, 0, true), "0:00");
        Test.assertEqual(Clock.text(9, 5, true), "9:05");
        Test.assertEqual(Clock.text(12, 30, true), "12:30");
        Test.assertEqual(Clock.text(23, 59, true), "23:59");
        return true;
    }

    // Midnight and noon are 12.
    (:test)
    static function on12HoursTheHourRunsFromOneToTwelve(logger as Test.Logger) as Boolean {
        Test.assertEqual(Clock.text(0, 0, false), "12:00");
        Test.assertEqual(Clock.text(9, 5, false), "9:05");
        Test.assertEqual(Clock.text(12, 30, false), "12:30");
        Test.assertEqual(Clock.text(13, 7, false), "1:07");
        Test.assertEqual(Clock.text(23, 59, false), "11:59");
        return true;
    }

    // The hour as the watch shows it, which always-on draws (§10): as it is on 24 hours; on 12,
    // 1 to 12, midnight and noon 12.
    (:test)
    static function theShownHourFollowsTheWatch(logger as Test.Logger) as Boolean {
        Test.assertEqual(Clock.shownHour(0, true), 0);
        Test.assertEqual(Clock.shownHour(9, true), 9);
        Test.assertEqual(Clock.shownHour(12, true), 12);
        Test.assertEqual(Clock.shownHour(23, true), 23);
        Test.assertEqual(Clock.shownHour(0, false), 12);
        Test.assertEqual(Clock.shownHour(1, false), 1);
        Test.assertEqual(Clock.shownHour(12, false), 12);
        Test.assertEqual(Clock.shownHour(13, false), 1);
        Test.assertEqual(Clock.shownHour(23, false), 11);
        return true;
    }

    // The date in English, Sat 19 Dec (§4.5): every weekday, Gregorian's 1 (Sunday) to 7, and every
    // month, 1 to 12; the day without a leading zero.
    (:test)
    static function theDateIsWeekdayDayMonth(logger as Test.Logger) as Boolean {
        var weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        for (var w = 1; w <= 7; w++) {
            Test.assertEqual(Clock.date(w, 19, 12), weekdays[w - 1] + " 19 Dec");
        }
        var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        for (var m = 1; m <= 12; m++) {
            Test.assertEqual(Clock.date(4, 20, m), "Wed 20 " + months[m - 1]);
        }
        Test.assertEqual(Clock.date(7, 19, 12), "Sat 19 Dec");
        Test.assertEqual(Clock.date(2, 1, 1), "Mon 1 Jan");
        Test.assertEqual(Clock.date(1, 31, 5), "Sun 31 May");
        return true;
    }

    // Today, as the watch has it, is a date the face can write: a weekday, a day and a month in range.
    (:test)
    static function todayIsADateTheFaceWrites(logger as Test.Logger) as Boolean {
        var today = Now.today();
        logger.debug("today " + Clock.date(today[0], today[1], today[2]));
        Test.assert(today[0] >= 1 && today[0] <= 7 && today[1] >= 1 && today[1] <= 31 && today[2] >= 1 && today[2] <= 12);
        return true;
    }

}
