using Toybox.Application;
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
        Test.assertEqual(settings.trail, 60);
        // The eyes' colour, and they are green.
        Test.assertEqual(settings.timeColour, 0xA9CF3E);
        Test.assertEqual(settings.trailColour, 0xE9DCCB);
        Test.assertEqual(settings.leaderColour, 0xE9DCCB);
        Test.assertEqual(settings.iris, Eyes.GREEN);
        Test.assertEqual(settings.openness, Eyes.WIDE_OPEN);
        Test.assertEqual(settings.pupil, Eyes.MEDIUM);
        Test.assertEqual(settings.lapBlink, Blink.HALF);
        Test.assertEqual(settings.casualBlink, 10);
        Test.assertEqual(settings.ticks, true);
        Test.assertEqual(settings.nose, true);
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
        chosen[2] = 7;
        Test.assertEqual(new Settings(chosen).leaderColour, 0x9FD3E6);
        chosen[3] = 2;
        Test.assertEqual(new Settings(chosen).leaderColour, 0xFE0101);
        return true;
    }

    // The middle of the chosen iris's gradient (§5.5), or the light grey whatever the eyes.
    (:test)
    static function theTimeTakesTheEyesColourUnlessLightGrey(logger as Test.Logger) as Boolean {
        var chosen = defaults();
        var middles = [0xF5B42E, 0xA9CF3E, 0x8EC9E8];
        for (var iris = 0; iris < 3; iris++) {
            chosen[4] = iris;
            chosen[1] = 0;
            Test.assertEqual(new Settings(chosen).timeColour, middles[iris]);
            chosen[1] = 1;
            Test.assertEqual(new Settings(chosen).timeColour, 0x9A8F84);
        }
        return true;
    }

    // An older build stored the paws' settings under keys this one no longer declares. Nothing
    // reads them for the face, and reading one, as anything might, gives the default, not an error.
    (:test)
    static function theSettingsOfOlderBuildsAreIgnored(logger as Test.Logger) as Boolean {
        var gone = ["timeMarks", "hourColour", "minuteColour"];
        var options = Options.all();
        for (var i = 0; i < gone.size(); i++) {
            for (var k = 0; k < options.size(); k++) {
                Test.assert(!options[k].key.equals(gone[i]));
            }
            var value = PropertyUtils.getChoice(gone[i], 0, 8);
            Test.assert(value >= 0 && value < 8);
        }
        Settings.read();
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
                var item = menu.getItem(i);
                Test.assertMessage(item != null && (item.getSubLabel() as String).equals(
                    Application.loadResource(option.values[now]) as String), option.key + " shows its value");
            }
        }
        return true;
    }

}
