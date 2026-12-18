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

    // The hour ticks run from 197.5 to 206.5 at 416 px, the one at 12 o'clock from 194.5: their
    // lengths, 9 and 12 px, are tools/make-artwork.py's (§3.1, §15). They end half a pixel short of
    // where a tip pixel's centre would leave the screen on some resolution, and start well clear of the
    // hour paw, on either layout, and of the eyes (the minute paw and the ring's outer prints may cover
    // their inner ends, by the owner's choice).
    (:test)
    static function theHourTicksEndInsideTheRimClearOfTheHourPawsAndTheEyes(logger as Test.Logger) as Boolean {
        var half = 4.5 / 416;
        var topHalf = 6.0 / 416;
        Test.assertMessage(near(Layout.TICKS + half, 206.5 / 416) && near(Layout.TICK_TOP + topHalf, 206.5 / 416),
            "every tick ends at 206.5, inside the rim");
        var inner = Layout.TICK_TOP - topHalf;
        Test.assertMessage(Layout.TICKS - half > inner, "the one at 12 o'clock reaches furthest in");
        // A paw's cell is 1.15 x its width each way (tools/make-artwork.py's paw()): the hour paw is
        // 1.5 x a 16 px print on the trail and 1.25 x on the inner ring.
        Test.assertMessage(inner > Layout.hourRadius(false) + 0.5 * 1.15 * 1.5 * 16 / 416,
            "the ticks start outside the hour paw on the trail");
        Test.assertMessage(inner > Layout.hourRadius(true) + 0.5 * 1.15 * 1.25 * 16 / 416,
            "and on the inner ring");
        // The eye box at size 1.05 is 126 x 84 at 416 px (§15), about each eye's centre.
        var x = Layout.EYE_X + 63.0 / 416;
        var y = (Layout.EYE_Y - 0.5).abs() + 42.0 / 416;
        Test.assertMessage(inner * inner > x * x + y * y, "and outside the eyes' boxes");
        return true;
    }

    (:test)
    static function aCellIsCentredOnItsPoint(logger as Test.Logger) as Boolean {
        Test.assertEqual(Layout.corner(0.5, 416, 0, 20), 198);
        Test.assertEqual(Layout.corner(0.0, 416, 0, 20), -10);
        // On the Venu Sq 2, the face's square is 308 px and starts 6 px in and 26 px down.
        Test.assertEqual(Layout.corner(0.5, 308, 6, 20), 150);
        Test.assertEqual(Layout.corner(0.5, 308, 26, 20), 170);
        return true;
    }

    // A square screen is all face. On a rectangular one the face is 96 % of the largest circle that
    // fits, an even number of pixels, centred (§2): 308 px on the Venu Sq 2, 430 on the Venu X1, the
    // sides tools/make-artwork.py draws their artwork at.
    (:test)
    static function theFaceIsCentredAndOnARectangle96PercentOfTheLargestCircle(logger as Test.Logger) as Boolean {
        Test.assert(near(Layout.RECTANGLE_SCALE, 0.96));
        var screens = [[416, 416], [390, 390], [320, 360], [448, 486], [360, 320]];
        var frames = [[416, 0, 0], [390, 0, 0], [308, 6, 26], [430, 9, 28], [308, 26, 6]];
        for (var i = 0; i < screens.size(); i++) {
            var f = Layout.frame(screens[i][0] as Number, screens[i][1] as Number);
            Test.assertMessage(f[0] == frames[i][0] && f[1] == frames[i][1] && f[2] == frames[i][2],
                screens[i] + " frames " + f);
        }
        return true;
    }

}
