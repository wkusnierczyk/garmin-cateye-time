using Toybox.Graphics;
using Toybox.Test;

import Toybox.Lang;


(:test)
class EyesTest {

    (:test)
    static function aShapesTwoEyesAreSideBySideInTheFont(logger as Test.Logger) as Boolean {
        Test.assertEqual(Eyes.glyph(0, 0), "A");
        Test.assertEqual(Eyes.glyph(0, 1), "B");
        Test.assertEqual(Eyes.glyph(Blink.SHUT, 1), "F");
        Test.assertEqual(Eyes.glyph(Eyes.ROUND, 0), "G");
        return true;
    }

    // The irises, the pupils and the lids are drawn at one corner, so their cells must be one
    // size, in every openness.
    (:test)
    static function theEyesPartsShareOneCell(logger as Test.Logger) as Boolean {
        var dc = (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
        var pupils = Glyphs.load(Rez.Fonts.Pupils);
        var width = dc.getTextWidthInPixels("A", pupils);
        var height = dc.getFontHeight(pupils);
        var lids = [Rez.Fonts.LidsSleepy, Rez.Fonts.LidsRelaxed, Rez.Fonts.LidsAlert, Rez.Fonts.LidsWide];
        for (var i = 0; i < lids.size(); i++) {
            var font = Glyphs.load(lids[i]);
            Test.assertEqual(dc.getTextWidthInPixels("F", font), width);
            Test.assertEqual(dc.getFontHeight(font), height);
        }
        var iris = Toybox.WatchUi.loadResource(Rez.Drawables.IrisGreenLeft) as Graphics.BitmapReference;
        Test.assertEqual(iris.getWidth(), width);
        Test.assertEqual(iris.getHeight(), height);
        return true;
    }

}
