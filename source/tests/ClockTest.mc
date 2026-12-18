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

    // Always-on's hour, two digits on 24 hours and on 12 (§10).
    (:test)
    static function theStackedHourIsTwoDigits(logger as Test.Logger) as Boolean {
        Test.assertEqual(Clock.stackedHour(0, true), "00");
        Test.assertEqual(Clock.stackedHour(9, true), "09");
        Test.assertEqual(Clock.stackedHour(12, true), "12");
        Test.assertEqual(Clock.stackedHour(23, true), "23");
        Test.assertEqual(Clock.stackedHour(0, false), "12");
        Test.assertEqual(Clock.stackedHour(1, false), "01");
        Test.assertEqual(Clock.stackedHour(9, false), "09");
        Test.assertEqual(Clock.stackedHour(12, false), "12");
        Test.assertEqual(Clock.stackedHour(13, false), "01");
        Test.assertEqual(Clock.stackedHour(23, false), "11");
        return true;
    }

}
