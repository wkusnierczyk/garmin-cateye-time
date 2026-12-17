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
            Dev.reading(700);
            Test.assertMessage(!Dev.charged(), "a discharge is no charge");
            Dev.reading(1000);
            Test.assertMessage(Dev.charged(), "charged to 100 %");
            Dev.reading(705);
            Test.assertMessage(Dev.charged(), "still charged since the reset, back down at 70.5 %");
            Test.assertEqual(Dev.state[Dev.BATTERY_LOW], 700);
            Test.assertEqual(Dev.state[Dev.BATTERY_NOW], 705);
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

    // Down by whole percents, as the watch reads it: never charged.
    (:test)
    static function aDischargeIsNeverACharge(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        try {
            Dev.state = Dev.fresh(Time.now().value(), 1000);
            for (var b = 1000; b >= 0; b -= 10) {
                Dev.reading(b);
            }
            Test.assertMessage(!Dev.charged(), "a discharge is no charge");
        } finally {
            Dev.state = was;
        }
        return true;
    }

}
