using Toybox.Test;

import Toybox.Lang;


(:test)
class TrailTest {

    (:test)
    static function olderPrintsAreBehindAcrossTheMinute(logger as Test.Logger) as Boolean {
        Test.assertEqual(Trail.slotOf(0, 0), 0);
        Test.assertEqual(Trail.slotOf(0, 1), 59);
        Test.assertEqual(Trail.slotOf(5, 59), 6);
        Test.assertEqual(Trail.slotOf(59, 59), 0);
        return true;
    }

    (:test)
    static function theHourPawMovesASlotEveryTwelveMinutes(logger as Test.Logger) as Boolean {
        Test.assertEqual(Trail.hourSlot(0, 0), 0);
        Test.assertEqual(Trail.hourSlot(12, 11), 0);
        Test.assertEqual(Trail.hourSlot(12, 12), 1);
        Test.assertEqual(Trail.hourSlot(15, 30), 17);
        Test.assertEqual(Trail.hourSlot(23, 59), 59);
        return true;
    }

    (:test)
    static function thePrintsFadeEvenlyToNothing(logger as Test.Logger) as Boolean {
        Test.assertEqual(Trail.opacity(0, 15), 1.0);
        Test.assertEqual(Trail.opacity(7, 15), 0.5);
        Test.assertEqual(Trail.opacity(14, 15), 0.0);
        Test.assertEqual(Trail.opacity(20, 15), 0.0);
        return true;
    }

    (:test)
    static function eachChannelFadesOnItsOwn(logger as Test.Logger) as Boolean {
        Test.assertEqual(Trail.faded(0xE9DCCB, 1.0), 0xE9DCCB);
        Test.assertEqual(Trail.faded(0xE9DCCB, 0.0), 0x000000);
        Test.assertEqual(Trail.faded(0xFF0002, 0.5), 0x800001);
        return true;
    }

    // Every length: the newest print has the leader's colour, and the oldest is left out.
    (:test)
    static function aTrailHasAShadeForEveryPrintThatShows(logger as Test.Logger) as Boolean {
        var lengths = [15, 30, 45, 60];
        for (var i = 0; i < lengths.size(); i++) {
            var shades = Trail.shades(0xFFFFFF, 0x123456, lengths[i]);
            Test.assertEqual(shades.size(), lengths[i] - 1);
            Test.assertEqual(shades[0], 0x123456);
            Test.assertMessage(shades[shades.size() - 1] > 0, "the last print drawn can be seen");
        }
        return true;
    }

}
