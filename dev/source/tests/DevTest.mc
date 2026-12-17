using Toybox.Test;
using Toybox.Time;

import Toybox.Lang;


// What Dev keeps of the battery's readings.
(:test)
class DevTest {

    // Reset at 80 %, down to 70 %, charged to 100 %, down again to 70.5 %: charged since the
    // reset, though the battery is now no higher than its lowest but half a percent.
    (:test)
    static function aChargeSinceTheResetIsRemembered(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        try {
            Dev.state = Dev.fresh(Time.now().value(), 800);
            Dev.reading(700, false);
            Test.assertMessage(!Dev.charged(), "a discharge is no charge");
            Dev.reading(1000, false);
            Test.assertMessage(Dev.charged(), "charged to 100 %");
            Dev.reading(705, false);
            Test.assertMessage(Dev.charged(), "still charged since the reset, back down at 70.5 %");
            Test.assertEqual(Dev.state[Dev.BATTERY_LOW], 700);
            Test.assertEqual(Dev.state[Dev.BATTERY_NOW], 705);
        } finally {
            Dev.state = was;
        }
        return true;
    }

    // A bounce of a reading or two is no charge; five percent up is, and so is the watch saying so.
    (:test)
    static function aBounceIsNoCharge(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        try {
            Dev.state = Dev.fresh(Time.now().value(), 800);
            Dev.reading(790, false);
            Dev.reading(800, false);
            Dev.reading(810, false);
            Dev.reading(830, false);
            Test.assertMessage(!Dev.charged(), "up 4 % from the lowest is a bounce");
            Dev.reading(840, false);
            Test.assertMessage(Dev.charged(), "up 5 % from the lowest is a charge");
            Dev.state = Dev.fresh(Time.now().value(), 800);
            Dev.reading(800, true);
            Test.assertMessage(Dev.charged(), "the watch said it was charging");
        } finally {
            Dev.state = was;
        }
        return true;
    }

    // What save() stores, load() reads back: every histogram and the state.
    (:test)
    static function theFiguresAreStoredAndReadBack(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        var wasPerf = Dev.perf;
        try {
            var perf = DevPerf.empty();
            DevPerf.add(perf, DevPerf.AWAKE, 27);
            DevPerf.add(perf, DevPerf.BUILD, 1500);
            Dev.perf = perf;
            Dev.state = Dev.fresh(12345, 777);
            Dev.save();
            Test.assertEqual(Dev.state[Dev.SKIPPED], 0);
            Dev.perf = DevPerf.empty();
            Dev.state = Dev.fresh(0, 0);
            Test.assertMessage(Dev.load(), "the stored figures load");
            Test.assertEqual(Dev.state[Dev.SINCE], 12345);
            Test.assertEqual(Dev.state[Dev.BATTERY_START], 777);
            Test.assertEqual(DevPerf.figures(Dev.perf, DevPerf.AWAKE)[DevPerf.TOP], 27);
            Test.assertEqual(DevPerf.figures(Dev.perf, DevPerf.BUILD)[DevPerf.TOP], 1500);
        } finally {
            Dev.state = was;
            Dev.perf = wasPerf;
        }
        return true;
    }

    // A save cut short after its first value, as the memory margin can: the stored state is the
    // earlier save's, the first histogram the new one's, and the two are not taken together.
    (:test)
    static function aSaveCutShortIsNotRead(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        var wasPerf = Dev.perf;
        try {
            Dev.perf = DevPerf.empty();
            Dev.state = Dev.fresh(111, 500);
            Dev.save();
            Test.assertMessage(Dev.load(), "a whole save loads");
            DevPerf.add(Dev.perf, DevPerf.AWAKE, 99);
            Dev.state[Dev.SINCE] = 222;
            Dev.store(1);
            Dev.state = Dev.fresh(0, 0);
            Test.assertMessage(!Dev.load(), "a save cut short does not load");
            Test.assertEqual(Dev.state[Dev.SINCE], 0);
            Dev.state = Dev.fresh(333, 500);
            Dev.save();
            Test.assertMessage(Dev.load(), "the next whole save loads");
            Test.assertEqual(Dev.state[Dev.SINCE], 333);
        } finally {
            Dev.state = was;
            Dev.perf = wasPerf;
        }
        return true;
    }

    // Down by whole percents, as the watch reads it: never charged.
    (:test)
    static function aDischargeIsNeverACharge(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        try {
            Dev.state = Dev.fresh(Time.now().value(), 1000);
            for (var b = 1000; b >= 0; b -= 10) {
                Dev.reading(b, false);
            }
            Test.assertMessage(!Dev.charged(), "a discharge is no charge");
        } finally {
            Dev.state = was;
        }
        return true;
    }

}
