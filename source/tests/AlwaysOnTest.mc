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

    // Wide enough for every time the face shows, on 24 hours or 12, and as high as its line,
    // even when the mask starts a pixel late, with a pixel to spare on every side for a watch
    // that puts glyphs one off.
    (:test)
    static function theMaskCoversEveryTime(logger as Test.Logger) as Boolean {
        var dc = (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
        var veil = Glyphs.load(Rez.Fonts.Veil);
        var digits = Glyphs.load(Rez.Fonts.Digits);
        var wide = dc.getTextWidthInPixels("A", veil);
        Test.assert(dc.getFontHeight(veil) >= dc.getFontHeight(digits) + 4);
        for (var hour = 0; hour < 24; hour++) {
            for (var minute = 0; minute < 60; minute++) {
                for (var h24 = 0; h24 < 2; h24++) {
                    var text = Clock.text(hour, minute, h24 == 1);
                    Test.assertMessage(wide >= dc.getTextWidthInPixels(text, digits) + 4, text + " is covered");
                }
            }
        }
        return true;
    }

}
