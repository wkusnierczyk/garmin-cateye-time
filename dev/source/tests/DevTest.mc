using Toybox.Application.Properties;
using Toybox.Application.Storage;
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

    // A day of figures to save: its reset's time, and one awake update of `ms`.
    private static function day(since as Number, ms as Number) as Void {
        Dev.perf = DevPerf.empty();
        DevPerf.add(Dev.perf, DevPerf.AWAKE, ms);
        Dev.state = Dev.fresh(since, 500);
    }

    // What a restart reads: the reset's time and the awake update's time, or [] for nothing.
    private static function restart() as Array<Number> {
        Dev.perf = DevPerf.empty();
        Dev.state = Dev.fresh(0, 0);
        if (!Dev.load()) {
            return [] as Array<Number>;
        }
        return [Dev.state[Dev.SINCE], DevPerf.figures(Dev.perf, DevPerf.AWAKE)[DevPerf.TOP]] as Array<Number>;
    }

    // A save cut short, after its first value or after every value but the header, as the memory
    // margin can: a restart reads the last whole save.
    (:test)
    static function aSaveCutShortLeavesTheLastWholeOne(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        var wasPerf = Dev.perf;
        try {
            Dev.load();
            day(111, 27);
            Dev.save();
            day(222, 99);
            Dev.store(1);
            Test.assertEqual(restart().toString(), [111, 27].toString());
            day(333, 55);
            Dev.store(DevPerf.HISTS + 1);
            Test.assertEqual(restart().toString(), [111, 27].toString());
            day(444, 44);
            Dev.save();
            Test.assertEqual(restart().toString(), [444, 44].toString());
        } finally {
            Dev.state = was;
            Dev.perf = wasPerf;
        }
        return true;
    }

    // Two saves cut short in a row, a restart between them and after: never a mix of days.
    (:test)
    static function twoCutSavesAcrossARestartNeverMix(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        var wasPerf = Dev.perf;
        try {
            Dev.load();
            day(111, 27);
            Dev.save();
            day(222, 99);
            Dev.store(DevPerf.HISTS);
            Test.assertEqual(restart().toString(), [111, 27].toString());
            day(333, 55);
            Dev.store(2);
            Test.assertEqual(restart().toString(), [111, 27].toString());
            day(444, 44);
            Dev.store(DevPerf.HISTS + 1);
            Test.assertEqual(restart().toString(), [111, 27].toString());
        } finally {
            Dev.state = was;
            Dev.perf = wasPerf;
        }
        return true;
    }

    // A set that fails to load, and the reset after it: the new day's save has a generation of
    // its own, above the stored header's, and loads.
    (:test)
    static function aGenerationIsNeverUsedTwice(logger as Test.Logger) as Boolean {
        var was = Dev.state;
        var wasPerf = Dev.perf;
        try {
            Dev.load();
            day(111, 27);
            Dev.save();
            var head = Dev.header() as Array<Number>;
            Storage.deleteValue(Dev.PERF_KEY + Dev.SETS[head[0]] + 0);
            Test.assertMessage(!Dev.load(), "a set missing a value does not load");
            Dev.reset();
            var after = Dev.header() as Array<Number>;
            Test.assertMessage(after[1] > head[1], "the reset's save has a newer generation");
            Test.assertMessage(after[0] != head[0], "and went to the other set");
            Test.assertMessage(Dev.load(), "and loads");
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


// The development build's menu: its own rows stay after the settings' and About (issue #51) when the
// menu is made again.
(:test)
class DevMenuTest {

    (:test)
    static function theBuildsRowsSurviveThePawsTurningOff(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("secondsPaws");
        Properties.setValue("secondsPaws", true);
        try {
            var menu = new DevMenu();
            var rows = SettingsTest.rowKeys(menu);
            Test.assertEqual(rows.size(), SettingsTest.expectedKeys(true).size() + 4);
            menu.step("secondsPaws");
            menu.refresh();
            rows = SettingsTest.rowKeys(menu);
            var settings = SettingsTest.expectedKeys(false);
            Test.assertEqual(rows.size(), settings.size() + 4);
            Test.assert(rows[settings.size()].equals(About.ID));
            Test.assert(rows[settings.size() + 1].equals(DevMenu.EDITION));
            Test.assert(rows[settings.size() + 3].equals(DevMenu.RESET));
        } finally {
            Properties.setValue("secondsPaws", before as Boolean);
        }
        return true;
    }

}
