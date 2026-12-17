using Toybox.Test;

import Toybox.Lang;


(:test)
class LayoutTest {

    private static function near(a as Float, b as Float) as Boolean {
        return (a - b).abs() < 0.0001;
    }

    (:test)
    static function slotsGoClockwiseFromTwelve(logger as Test.Logger) as Boolean {
        var expected = [[0.5, 0.1], [0.9, 0.5], [0.5, 0.9], [0.1, 0.5]];
        for (var i = 0; i < 4; i++) {
            var p = Layout.slotPoint(i * 15, 0.4);
            Test.assertMessage(near(p[0], expected[i][0] as Float) && near(p[1], expected[i][1] as Float),
                "slot " + (i * 15) + " is at " + p);
        }
        return true;
    }

    // The gait: even slots outside the track, odd ones inside, on either layout.
    (:test)
    static function feetAlternateAcrossTheTrack(logger as Test.Logger) as Boolean {
        Test.assert(near(Layout.printRadius(0, false), 185.0 / 416));
        Test.assert(near(Layout.printRadius(59, false), 175.0 / 416));
        Test.assert(near(Layout.printRadius(0, true), 191.0 / 416));
        Test.assert(near(Layout.printRadius(1, true), 181.0 / 416));
        return true;
    }

    // Like an analog watch's hands, the hour is the shorter one; on the inner ring they share it.
    (:test)
    static function theHourPawIsInsideAndTheMinutePawOutside(logger as Test.Logger) as Boolean {
        Test.assert(near(Layout.hourRadius(false), 171.0 / 416));
        Test.assert(near(Layout.minuteRadius(false), 189.0 / 416));
        Test.assert(near(Layout.hourRadius(true), 162.0 / 416));
        Test.assert(near(Layout.minuteRadius(true), 162.0 / 416));
        return true;
    }

    (:test)
    static function aCellIsCentredOnItsPoint(logger as Test.Logger) as Boolean {
        Test.assertEqual(Layout.corner(0.5, 416, 20), 198);
        Test.assertEqual(Layout.corner(0.0, 416, 20), -10);
        return true;
    }

}
