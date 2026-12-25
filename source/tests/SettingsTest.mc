using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.WatchUi;
using Toybox.Test;

import Toybox.Lang;


(:test)
class SettingsTest {

    private static function defaults() as Array<Number> {
        var options = Options.all();
        var chosen = [] as Array<Number>;
        for (var i = 0; i < options.size(); i++) {
            chosen.add(options[i].fallback);
        }
        return chosen;
    }

    // design/DESIGN.md §11's defaults, by what they mean to the face.
    (:test)
    static function theDefaultsAreTheDesigns(logger as Test.Logger) as Boolean {
        var settings = new Settings(defaults());
        // On, but on a screen with no paws (issue #61).
        Test.assertEqual(settings.paws, Settings.pawsOnScreen());
        Test.assertEqual(settings.trail, 60);
        // The eyes' colour, and they are green; on MIP the flat green (issue #71).
        Test.assertEqual(settings.timeColour, Settings.flatIrises() ? 0x55FF00 : 0xA9CF3E);
        Test.assertEqual(settings.time, true);
        Test.assertEqual(settings.trailColour, 0xE9DCCB);
        Test.assertEqual(settings.leaderColour, 0xE9DCCB);
        Test.assertEqual(settings.iris, Eyes.GREEN);
        Test.assertEqual(settings.saturated, false);
        Test.assertEqual(settings.openness, Eyes.WIDE_OPEN);
        Test.assertEqual(settings.pupil, Eyes.MEDIUM);
        Test.assertEqual(settings.lapBlink, Blink.HALF);
        Test.assertEqual(settings.casualBlink, 10);
        Test.assertEqual(settings.ticks, true);
        Test.assertEqual(settings.nose, true);
        Test.assertEqual(settings.date, true);
        return true;
    }

    // A value a setting offers and the face has no meaning for would be an index past an end.
    (:test)
    static function everyValueOfEverySettingMeansSomething(logger as Test.Logger) as Boolean {
        var options = Options.all();
        for (var i = 0; i < options.size(); i++) {
            for (var value = 0; value < options[i].values.size(); value++) {
                var chosen = defaults();
                chosen[i] = value;
                new Settings(chosen);
            }
        }
        Test.assertEqual(Options.colours().size(), Settings.PALETTE.size());
        return true;
    }

    (:test)
    static function theNewestPrintTakesTheTrailsColourUnlessGivenOne(logger as Test.Logger) as Boolean {
        var chosen = defaults();
        chosen[4] = 7;
        Test.assertEqual(new Settings(chosen).leaderColour, 0x9FD3E6);
        chosen[5] = 2;
        Test.assertEqual(new Settings(chosen).leaderColour, 0xFE0101);
        return true;
    }

    // The middle of the chosen iris's gradient (§5.5), at the intensity, or the light grey whatever
    // the eyes: Amber, Green, Blue their own; the rainbows yellow; Split the right eye's Amber;
    // Adaptive and Changing their hue of the moment, Green until the face sets one. On MIP the flat
    // colours, whatever Intensity says (issue #71).
    (:test)
    static function theTimeTakesTheEyesColourUnlessLightGrey(logger as Test.Logger) as Boolean {
        var chosen = defaults();
        var flat = Settings.flatIrises();
        var middles = [
            [0xF5B42E, 0xA9CF3E, 0x8EC9E8, 0xEED64E, 0xEED64E, 0xF5B42E, 0xA9CF3E, 0xA9CF3E],
            [0xFF9A00, 0x7ED600, 0x1FA8FF, 0xFFE500, 0xFFE500, 0xFF9A00, 0x7ED600, 0x7ED600]
        ];
        var flats = [0xFFAA00, 0x55FF00, 0x00AAFF, 0xFFFF00, 0xFFFF00, 0xFFAA00, 0x55FF00, 0x55FF00];
        for (var intensity = 0; intensity < 2; intensity++) {
            for (var iris = 0; iris < 8; iris++) {
                chosen[6] = iris;
                chosen[7] = intensity;
                chosen[2] = 0;
                var settings = new Settings(chosen);
                Test.assertEqual(settings.timeColour, flat ? flats[iris] : middles[intensity][iris]);
                Test.assertEqual(settings.saturated, !flat && intensity == 1);
                chosen[2] = 1;
                Test.assertEqual(new Settings(chosen).timeColour, 0x9A8F84);
            }
        }
        return true;
    }

    // Adaptive's and Changing's hue, set by the face, colours the time; a hue already set is no change.
    (:test)
    static function aNewHueColoursTheTime(logger as Test.Logger) as Boolean {
        var chosen = defaults();
        chosen[6] = Eyes.CHANGING;
        var settings = new Settings(chosen);
        Test.assert(settings.colour.follows());
        Test.assert(settings.setHue(Hues.PINK));
        Test.assertEqual(settings.timeColour, Settings.flatIrises() ? 0xFF55AA : 0xE99AC2);
        Test.assert(!settings.setHue(Hues.PINK));
        chosen[6] = Eyes.SPLIT;
        Test.assert(!new Settings(chosen).colour.follows());
        return true;
    }

    // An older build stored the paws' settings under keys this one no longer declares: no option
    // reads them, and the settings still build.
    (:test)
    static function theSettingsOfOlderBuildsAreIgnored(logger as Test.Logger) as Boolean {
        var gone = ["timeMarks", "hourColour", "minuteColour"];
        var options = Options.all();
        for (var i = 0; i < gone.size(); i++) {
            for (var k = 0; k < options.size(); k++) {
                Test.assert(!options[k].key.equals(gone[i]));
            }
        }
        Settings.read();
        return true;
    }

    // The seconds paws off keep the trail's own settings as they are, to come back with the paws.
    (:test)
    static function thePawsOffKeepTheTrailsSettings(logger as Test.Logger) as Boolean {
        var chosen = defaults();
        chosen[0] = 0;
        chosen[1] = 1;
        chosen[4] = 7;
        var settings = new Settings(chosen);
        Test.assertEqual(settings.paws, false);
        Test.assertEqual(settings.trail, 30);
        Test.assertEqual(settings.trailColour, 0x9FD3E6);
        return true;
    }

    // The keys of a menu's rows, in order, up to the first missing row.
    static function rowKeys(menu as WatchUi.Menu2) as Array<String> {
        var keys = [] as Array<String>;
        for (var i = 0; menu.getItem(i) != null; i++) {
            keys.add((menu.getItem(i) as WatchUi.MenuItem).getId() as String);
        }
        return keys;
    }

    // The keys of the settings, without the trail's when the paws are off; on a screen with no paws
    // (issue #61), without Seconds paws either, and without the trail's whatever paws says; on a MIP
    // screen, without Intensity (issue #71).
    static function expectedKeys(paws as Boolean) as Array<String> {
        var screen = Settings.pawsOnScreen();
        var flat = Settings.flatIrises();
        var options = Options.all();
        var keys = [] as Array<String>;
        for (var i = 0; i < options.size(); i++) {
            var key = options[i].key;
            // The trail's settings, named here rather than taken from SettingsMenu.TRAIL.
            if (((paws && screen) || ["trailLength", "trailColour", "leaderColour"].indexOf(key) < 0)
                && (screen || !key.equals("secondsPaws")) && !(flat && key.equals("intensity"))) {
                keys.add(key);
            }
        }
        return keys;
    }

    // The menu's rows: the settings' keys, then About (issue #51).
    static function expectedRows(paws as Boolean) as Array<String> {
        return expectedKeys(paws).add(About.ID);
    }

    static function sameKeys(a as Array<String>, b as Array<String>) as Boolean {
        if (a.size() != b.size()) {
            return false;
        }
        for (var i = 0; i < a.size(); i++) {
            if (!a[i].equals(b[i])) {
                return false;
            }
        }
        return true;
    }

    // With the paws off, the watch's menu has no rows for the trail's settings; stepping the paws on
    // brings them back in their places, and off again takes them out (issue #41).
    (:test)
    static function theMenuHidesTheTrailsRowsWithThePawsOff(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("secondsPaws");
        Properties.setValue("secondsPaws", false);
        try {
            var menu = new SettingsMenu();
            Test.assertEqual(expectedKeys(false).size(),
                Options.all().size() - (Settings.pawsOnScreen() ? 3 : 4) - (Settings.flatIrises() ? 1 : 0));
            Test.assertMessage(sameKeys(rowKeys(menu), expectedRows(false)), "no trail rows with the paws off");
            var first = menu.getItem(0);
            Test.assertMessage(!Settings.pawsOnScreen() || first != null && (first.getSubLabel() as String).equals(
                Application.loadResource(Rez.Strings.Off) as String), "the paws show Off");
            menu.step("secondsPaws");
            menu.refresh();
            Test.assertMessage(sameKeys(rowKeys(menu), expectedRows(true)), "every row with the paws on");
            menu.step("secondsPaws");
            menu.refresh();
            Test.assertMessage(sameKeys(rowKeys(menu), expectedRows(false)), "the trail rows gone again");
        } finally {
            Properties.setValue("secondsPaws", before as Boolean);
        }
        return true;
    }

    (:test)
    static function steppingGoesRoundToTheFirstValue(logger as Test.Logger) as Boolean {
        var options = Options.all();
        for (var i = 0; i < options.size(); i++) {
            Test.assertEqual(options[i].after(0), 1);
            Test.assertEqual(options[i].after(options[i].values.size() - 1), 0);
        }
        return true;
    }

    // Each row steps its own property, shows the new value, and comes round to the first.
    (:test)
    static function theMenuStepsEverySettingRound(logger as Test.Logger) as Boolean {
        var paws = Properties.getValue("secondsPaws");
        // With the paws on, every setting has its row.
        Properties.setValue("secondsPaws", true);
        try {
            var menu = new SettingsMenu();
            var options = Options.all();
            for (var i = 0; i < options.size(); i++) {
                var option = options[i];
                var before = option.read();
                for (var n = 1; n <= option.values.size(); n++) {
                    menu.step(option.key);
                    menu.refresh();
                    var now = (before + n) % option.values.size();
                    Test.assertEqualMessage(option.read(), now, option.key + " after " + n + " steps");
                    var at = menu.findItemById(option.key);
                    // On a screen with no paws (issue #61), the paws and the trail's have no row; on
                    // MIP, Intensity (issue #71).
                    if (expectedKeys(true).indexOf(option.key) < 0) {
                        Test.assertMessage(at < 0, option.key + " has no row on this screen");
                        continue;
                    }
                    var item = at >= 0 ? menu.getItem(at) : null;
                    Test.assertMessage(item != null && (item.getSubLabel() as String).equals(
                        Application.loadResource(option.values[now]) as String), option.key + " shows its value");
                }
            }
        } finally {
            Properties.setValue("secondsPaws", paws as Boolean);
        }
        return true;
    }

}
