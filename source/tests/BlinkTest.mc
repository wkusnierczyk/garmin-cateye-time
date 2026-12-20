using Toybox.Test;

import Toybox.Lang;


(:test)
class BlinkTest {

    private static function lids(minute as Number, second as Number, depth as Blink.Lid) as String {
        var both = Blink.lap(minute, second, depth);
        return both[0] + "," + both[1];
    }

    private static function casual(left as Blink.Lid, right as Blink.Lid) as String {
        var both = Blink.casual([left, right]);
        return both[0] + "," + both[1];
    }

    // A new minute blinks the right eye, a new hour both, for the seconds :00 and :01.
    (:test)
    static function aNewMinuteBlinksTheRightEyeAndANewHourBoth(logger as Test.Logger) as Boolean {
        Test.assertEqual(lids(7, 0, Blink.HALF), "0,1");
        Test.assertEqual(lids(7, 1, Blink.SHUT), "0,2");
        Test.assertEqual(lids(0, 0, Blink.HALF), "1,1");
        Test.assertEqual(lids(0, 1, Blink.SHUT), "2,2");
        Test.assertEqual(lids(0, 2, Blink.SHUT), "0,0");
        Test.assertEqual(lids(7, 59, Blink.SHUT), "0,0");
        Test.assertEqual(lids(0, 0, Blink.OPEN), "0,0");
        return true;
    }

    private static function at(minute as Number, second as Number, depth as Blink.Lid, blinking as Boolean,
        resting as Boolean) as String {
        var both = Blink.at(minute, second, depth, blinking, resting);
        return both[0] + "," + both[1];
    }

    // Awake, an update draws the lap blink's lids, and half shuts both for a casual blink.
    (:test)
    static function anUpdateDrawsTheBlinksAwake(logger as Test.Logger) as Boolean {
        Test.assertEqual(at(7, 0, Blink.SHUT, false, false), "0,2");
        Test.assertEqual(at(0, 1, Blink.HALF, false, false), "1,1");
        Test.assertEqual(at(7, 30, Blink.SHUT, false, false), "0,0");
        Test.assertEqual(at(7, 30, Blink.SHUT, true, false), "1,1");
        Test.assertEqual(at(7, 0, Blink.SHUT, true, false), "1,2");
        return true;
    }

    // Resting, the awake face in low power on a MIP screen (issue #61), the eyes are open at every
    // update: it comes once a minute, at :00, where a lap blink would hold them shut for the minute.
    (:test)
    static function theEyesAreOpenInLowPowerOnMip(logger as Test.Logger) as Boolean {
        for (var minute = 0; minute < 60; minute += 7) {
            for (var second = 0; second < 3; second++) {
                for (var depth = Blink.OPEN; depth <= Blink.SHUT; depth++) {
                    Test.assertEqualMessage(at(minute, second, depth as Blink.Lid, true, true), "0,0",
                        minute + ":" + second + " at depth " + depth);
                    Test.assertEqual(at(minute, second, depth as Blink.Lid, false, true), "0,0");
                }
            }
        }
        return true;
    }

    (:test)
    static function theGapIsTheIntervalGiveOrTakeTwoFifths(logger as Test.Logger) as Boolean {
        Test.assertEqual(Blink.gap(10, 0.0), 6);
        Test.assertEqual(Blink.gap(10, 0.5), 10);
        Test.assertEqual(Blink.gap(10, 1.0), 14);
        Test.assertEqualMessage(Blink.gap(3, 0.0), 2, "the eyes open between two blinks");
        return true;
    }

    (:test)
    static function theFirstBlinkIsAnywhereInTheInterval(logger as Test.Logger) as Boolean {
        Test.assertEqual(Blink.first(10, 0.0), 1);
        Test.assertEqual(Blink.first(10, 1.0), 10);
        Test.assertEqual(Blink.first(30, 0.5), 16);
        return true;
    }

    // A casual blink half shuts both eyes, and leaves an eye a lap blink has further down.
    (:test)
    static function aCasualBlinkHalfShutsBothEyes(logger as Test.Logger) as Boolean {
        Test.assertEqual(casual(Blink.OPEN, Blink.OPEN), "1,1");
        Test.assertEqual(casual(Blink.OPEN, Blink.SHUT), "1,2");
        Test.assertEqual(casual(Blink.HALF, Blink.HALF), "1,1");
        Test.assertEqual(casual(Blink.SHUT, Blink.SHUT), "2,2");
        Test.assertEqual(casual(Blink.SHUT, Blink.OPEN), "2,1");
        return true;
    }

    // With random at a half the first blink is 6 s on, and every gap after it the interval itself.
    (:test)
    static function aCasualBlinkLastsOneSecondAndComesBack(logger as Test.Logger) as Boolean {
        var blink = new CasualBlink();
        for (var now = 100; now <= 130; now++) {
            var due = now == 106 || now == 116 || now == 126;
            Test.assertEqualMessage(blink.blinks(now, 10, 0.5, false), due, "at " + now);
            Test.assertEqualMessage(blink.blinks(now, 10, 0.5, false), due, "at " + now + ", drawn again");
        }
        return true;
    }

    (:test)
    static function aBlinkMissedWhileAsleepIsDropped(logger as Test.Logger) as Boolean {
        var blink = new CasualBlink();
        Test.assertEqual(blink.blinks(100, 10, 0.5, false), false);
        Test.assertEqualMessage(blink.blinks(500, 10, 0.5, false), false, "long after it was due");
        Test.assertEqualMessage(blink.blinks(506, 10, 0.5, false), true, "a first gap after waking");
        return true;
    }

    // The wake blink: in the first second awake, due or not, drawn twice with one answer; the next
    // a whole gap after it (6 to 14 s at 10 s), never in the second after; none with the blink off.
    (:test)
    static function aWakeBlinksAtOnceAndTheNextIsAGapAfter(logger as Test.Logger) as Boolean {
        var blink = new CasualBlink();
        Test.assertEqual(blink.blinks(100, 10, 0.5, false), false);
        Test.assertEqualMessage(blink.blinks(500, 10, 0.0, true), true, "on waking");
        Test.assertEqualMessage(blink.blinks(500, 10, 0.0, false), true, "on waking, drawn again");
        for (var now = 501; now < 506; now++) {
            Test.assertEqualMessage(blink.blinks(now, 10, 0.0, false), false, "at " + now);
        }
        Test.assertEqualMessage(blink.blinks(506, 10, 0.0, false), true, "a whole gap after");
        Test.assertEqualMessage(blink.blinks(900, 0, 0.0, true), false, "off");
        return true;
    }

    // A casual blink due in the second of the wake is the wake blink: one blink, and one next.
    (:test)
    static function aBlinkDueOnWakingIsTheWakeBlink(logger as Test.Logger) as Boolean {
        var blink = new CasualBlink();
        Test.assertEqual(blink.blinks(100, 10, 0.5, false), false);
        Test.assertEqual(blink.blinks(106, 10, 0.5, true), true);
        Test.assertEqual(blink.blinks(107, 10, 0.5, false), false);
        Test.assertEqual(blink.blinks(116, 10, 0.5, false), true);
        return true;
    }

    (:test)
    static function aNewIntervalTakesEffectAtOnce(logger as Test.Logger) as Boolean {
        var blink = new CasualBlink();
        blink.blinks(100, 30, 0.5, false);
        Test.assertEqual(blink.blinks(101, 3, 0.5, false), false);
        Test.assertEqualMessage(blink.blinks(103, 3, 0.5, false), true, "not at 116");
        Test.assertEqualMessage(blink.blinks(106, 0, 0.5, false), false, "off");
        return true;
    }

}
