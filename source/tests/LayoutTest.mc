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

    // The hour ticks run from 200.5 to 206.5 at 416 px, on either layout: outside the minute paws and
    // the inner ring's outer prints, which reach 200 and 199, and inside the rim (§3.1, §4.3). Their
    // length, 6 px at 416, is tools/make-artwork.py's; the reaches were measured on the artwork.
    (:test)
    static function theHourTicksSitBetweenTheMinutePawsAndTheRim(logger as Test.Logger) as Boolean {
        var half = 3.0 / 416;
        var inner = Layout.TICKS - half;
        Test.assert(near(Layout.TICKS, 203.5 / 416));
        Test.assertMessage(inner > 200.0 / 416, "the ticks' inner end must be outside the minute paw's reach");
        Test.assertMessage(inner > 199.0 / 416, "and outside the inner ring's outer prints'");
        Test.assertMessage(Layout.TICKS + half < 0.5, "and the outer end inside the rim");
        return true;
    }

    (:test)
    static function aCellIsCentredOnItsPoint(logger as Test.Logger) as Boolean {
        Test.assertEqual(Layout.corner(0.5, 416, 0, 20), 198);
        Test.assertEqual(Layout.corner(0.0, 416, 0, 20), -10);
        // On the Venu Sq 2, the face's square starts 20 px down.
        Test.assertEqual(Layout.corner(0.5, 320, 20, 20), 170);
        return true;
    }

    // The face is the largest circle that fits, centred; a square screen is all face.
    (:test)
    static function theFaceIsTheLargestCircleThatFitsCentred(logger as Test.Logger) as Boolean {
        var screens = [[416, 416], [320, 360], [448, 486], [360, 320]];
        var frames = [[416, 0, 0], [320, 0, 20], [448, 0, 19], [320, 20, 0]];
        for (var i = 0; i < screens.size(); i++) {
            var f = Layout.frame(screens[i][0] as Number, screens[i][1] as Number);
            Test.assertMessage(f[0] == frames[i][0] && f[1] == frames[i][1] && f[2] == frames[i][2],
                screens[i] + " frames " + f);
        }
        return true;
    }

}
