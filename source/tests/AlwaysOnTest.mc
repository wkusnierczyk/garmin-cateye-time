using Toybox.Graphics;
using Toybox.Test;

import Toybox.Lang;


(:test)
class AlwaysOnTest {

    // The mask's own top left pixel is black, so a pixel's parity is the mask's start's.
    private static function black(x as Number, y as Number, minute as Number) as Number {
        return (AlwaysOn.start(x, y, minute) + y) & 1;
    }

    // Wherever the mask is, so that overlapping masks black out the same pixels.
    (:test)
    static function theBlackPixelsAreTheSameWhereverTheMaskIs(logger as Test.Logger) as Boolean {
        for (var x = -3; x < 4; x++) {
            for (var y = -3; y < 4; y++) {
                Test.assertEqual(black(x, y, 8), black(0, 0, 8));
                Test.assert(AlwaysOn.start(x, y, 8) - x <= 1 && AlwaysOn.start(x, y, 8) >= x);
            }
        }
        return true;
    }

    // Every minute, the one from :59 to :00 included.
    (:test)
    static function thePixelsSwapEveryMinute(logger as Test.Logger) as Boolean {
        for (var minute = 0; minute < 60; minute++) {
            Test.assertNotEqual(black(5, 9, minute), black(5, 9, (minute + 1) % 60));
        }
        return true;
    }

    private static function defaults() as Array<Number> {
        var options = Options.all();
        var chosen = [] as Array<Number>;
        for (var i = 0; i < options.size(); i++) {
            chosen.add(options[i].fallback);
        }
        return chosen;
    }

    private static function dc() as Graphics.Dc {
        return (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
    }

    // Over the eyes and the widest time, even when the mask starts a pixel late, with a pixel to
    // spare on every side for a watch that puts glyphs one off.
    (:test)
    static function theVeilCoversTheBlock(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var scene = new AlwaysOnScene(canvas, new Settings(defaults()));
        var right = scene.timeX + 4 * scene.cell + scene.colon;
        var eyesHigh = canvas.getFontHeight(scene.eyes);
        var digitsHigh = canvas.getFontHeight(scene.digits);
        var top = scene.eyesY < scene.timeY ? scene.eyesY : scene.timeY;
        var bottom = scene.eyesY + eyesHigh > scene.timeY + digitsHigh ? scene.eyesY + eyesHigh : scene.timeY + digitsHigh;
        Test.assert(scene.veilX + 1 < scene.eyesX);
        Test.assert(scene.veilX + canvas.getTextWidthInPixels(AlwaysOnScene.VEIL, scene.veil) > right);
        Test.assert(scene.veilY < top);
        Test.assert(scene.veilY + canvas.getFontHeight(scene.veil) > bottom);
        // One row: the time starts where the eyes' cell ends, which holds the space between them;
        // the pair is about as high as the digits (53 and 50 px at 416), and far wider than a digit.
        Test.assert(scene.timeX == scene.eyesX + canvas.getTextWidthInPixels("A", scene.eyes));
        Test.assert(4 * eyesHigh >= 3 * digitsHigh && 3 * eyesHigh <= 4 * digitsHigh);
        Test.assert(canvas.getTextWidthInPixels("A", scene.eyes) > 3 * scene.cell);
        return true;
    }

    // The block, the eyes and the widest time, is centred, and the eyes stand still: every digit is
    // as wide as the next, so no digit moves when another changes, and the time starts at the same
    // place whatever it is. The hour, the colon and the minutes are drawn where Clock.text's H:MM,
    // the awake face's, would put them, on 24 hours or 12. The places themselves are worked out once.
    (:test)
    static function theBlockStandsStill(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var scene = new AlwaysOnScene(canvas, new Settings(defaults()));
        var cell = scene.cell;
        for (var digit = 0; digit < 10; digit++) {
            Test.assertEqual(canvas.getTextWidthInPixels(digit.format("%d"), scene.digits), cell);
        }
        Test.assertEqual(canvas.getTextWidthInPixels(":", scene.digits), scene.colon);
        for (var hour = 0; hour < 24; hour++) {
            for (var h24 = 0; h24 < 2; h24++) {
                var shown = Clock.shownHour(hour, h24 == 1);
                for (var minute = 0; minute < 60; minute += 7) {
                    var text = Clock.text(hour, minute, h24 == 1);
                    var hourText = shown.format("%d");
                    Test.assertMessage(scene.colonX(shown) == scene.timeX
                        + canvas.getTextWidthInPixels(hourText, scene.digits), text);
                    Test.assertMessage(scene.colonX(shown) + scene.colon + 2 * cell == scene.timeX
                        + canvas.getTextWidthInPixels(text, scene.digits), text);
                }
            }
        }
        var width = canvas.getWidth();
        var pair = canvas.getTextWidthInPixels("A", scene.eyes);
        Test.assert((2 * scene.eyesX + pair + 4 * cell + scene.colon - width).abs() <= 1);
        Test.assert((2 * scene.veilX + canvas.getTextWidthInPixels(AlwaysOnScene.VEIL, scene.veil) - width).abs() <= 1);
        var height = canvas.getHeight();
        Test.assert((2 * scene.eyesY + canvas.getFontHeight(scene.eyes) - height).abs() <= 1);
        Test.assert((2 * scene.timeY + canvas.getFontHeight(scene.digits) - height).abs() <= 1);
        Test.assert((2 * scene.veilY + canvas.getFontHeight(scene.veil) - height).abs() <= 1);
        return true;
    }

    // The eyes as open as Eyes has them, A to D for Sleepy to Wide, and Pupils' pupils, E to H for
    // Slit to Wide; every glyph is in the font, in the one cell. The defaults, Wide and Medium, are
    // the eyes always-on had before it followed the settings (issue #44).
    (:test)
    static function theEyesFollowTheSettings(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var chosen = defaults();
        var fills = ["A", "B", "C", "D"];
        var pupils = ["E", "F", "G", "H"];
        for (var openness = 0; openness < 4; openness++) {
            for (var pupil = 0; pupil < 4; pupil++) {
                chosen[8] = openness;
                chosen[9] = pupil;
                var scene = new AlwaysOnScene(canvas, new Settings(chosen));
                Test.assertEqual(scene.fill, fills[openness]);
                Test.assertEqual(scene.pupils, pupils[pupil]);
                var cell = canvas.getTextWidthInPixels("A", scene.eyes);
                Test.assert(cell > 0);
                Test.assertEqual(canvas.getTextWidthInPixels(scene.fill, scene.eyes), cell);
                Test.assertEqual(canvas.getTextWidthInPixels(scene.pupils, scene.eyes), cell);
            }
        }
        var scene = new AlwaysOnScene(canvas, new Settings(defaults()));
        Test.assertEqual(scene.fill, "D");
        Test.assertEqual(scene.pupils, "G");
        return true;
    }

    // The digits in the eyes' colour, the iris's middle as awake, or with Light grey in always-on's
    // own grey, not the awake one; the eyes in the iris's colour either way.
    (:test)
    static function theDigitsFollowTheTimeColour(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var chosen = defaults();
        var flat = Settings.flatIrises();
        var middles = flat ? [0xFFAA00, 0x55FF00, 0x00AAFF] : [0xF5B42E, 0xA9CF3E, 0x8EC9E8];
        for (var iris = 0; iris < 3; iris++) {
            chosen[6] = iris;
            chosen[2] = 0;
            var scene = new AlwaysOnScene(canvas, new Settings(chosen));
            Test.assertEqual(scene.digitsColour, middles[iris]);
            Test.assertEqual(scene.eyesColours[0], middles[iris]);
            Test.assertEqual(scene.eyesColours[1], middles[iris]);
            chosen[2] = 1;
            var settings = new Settings(chosen);
            scene = new AlwaysOnScene(canvas, settings);
            Test.assertEqual(scene.digitsColour, 0xA8A8A8);
            Test.assertEqual(scene.eyesColours[0], middles[iris]);
            // The awake time keeps its own grey.
            Test.assertEqual(settings.timeColour, 0x9A8F84);
        }
        return true;
    }

    // Split's eyes each their own colour, Blue on the left and Amber on the right, the time Amber; a
    // rainbow's both yellow, as its time (§10). Saturated's middles where the screen has Intensity.
    (:test)
    static function splitsEyesAreEachTheirOwnAndARainbowsYellow(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var chosen = defaults();
        var flat = Settings.flatIrises();
        chosen[7] = 1;
        chosen[6] = Eyes.SPLIT;
        var scene = new AlwaysOnScene(canvas, new Settings(chosen));
        Test.assertEqual(scene.eyesColours[0], flat ? 0x00AAFF : 0x1FA8FF);
        Test.assertEqual(scene.eyesColours[1], flat ? 0xFFAA00 : 0xFF9A00);
        Test.assertEqual(scene.digitsColour, flat ? 0xFFAA00 : 0xFF9A00);
        // The gap between the eyes, inside the eyes' cell.
        var pair = canvas.getTextWidthInPixels("A", scene.eyes);
        Test.assert(scene.split > scene.eyesX + pair / 4 && scene.split < scene.eyesX + pair / 2);
        for (var iris = Eyes.RED_RAINBOW; iris <= Eyes.VIOLET_RAINBOW; iris++) {
            chosen[6] = iris;
            chosen[7] = 0;
            scene = new AlwaysOnScene(canvas, new Settings(chosen));
            Test.assertEqual(scene.eyesColours[0], flat ? 0xFFFF00 : 0xEED64E);
            Test.assertEqual(scene.eyesColours[1], scene.eyesColours[0]);
            Test.assertEqual(scene.digitsColour, scene.eyesColours[0]);
        }
        return true;
    }

    // Adaptive's colours follow its hue as the face sets it, at always-on's next update.
    (:test)
    static function adaptivesColoursFollowItsHue(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var chosen = defaults();
        chosen[6] = Eyes.ADAPTIVE;
        var settings = new Settings(chosen);
        var scene = new AlwaysOnScene(canvas, settings);
        settings.setHue(Hues.VIOLET);
        scene.draw(canvas, 10, 8);
        Test.assertEqual(scene.eyesColours[0], settings.colour.colourOf(Hues.VIOLET));
        Test.assertEqual(scene.digitsColour, settings.colour.colourOf(Hues.VIOLET));
        return true;
    }

}
