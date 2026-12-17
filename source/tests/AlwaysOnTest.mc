using Toybox.Graphics;
using Toybox.Test;

import Toybox.Lang;


(:test)
class AlwaysOnTest {

    // The mask's own top left pixel is black, so a pixel's parity is the mask's start's.
    private static function black(x as Number, y as Number, minute as Number) as Number {
        return (AlwaysOn.start(x, y, minute) + y) & 1;
    }

    // Wherever the paw is, so that overlapping masks black out the same pixels.
    (:test)
    static function theBlackPixelsAreTheSameForEveryPaw(logger as Test.Logger) as Boolean {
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

    // Wide enough for a paw's cell even when it starts a pixel late, with a pixel to spare on
    // every side for a watch that puts glyphs one off.
    (:test)
    static function theMaskCoversEveryPawsCell(logger as Test.Logger) as Boolean {
        var dc = (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
        var mask = dc.getFontHeight(Glyphs.load(Rez.Fonts.Veil));
        var paws = [Rez.Fonts.Hands, Rez.Fonts.RingHour, Rez.Fonts.RingMinute];
        for (var i = 0; i < paws.size(); i++) {
            Test.assert(mask >= dc.getFontHeight(Glyphs.load(paws[i])) + 4);
        }
        return true;
    }

}
