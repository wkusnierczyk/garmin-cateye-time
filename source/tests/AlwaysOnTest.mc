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

    private static function dc() as Graphics.Dc {
        return (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
    }

    // Over both rows and the eyes, even when the mask starts a pixel late, with a pixel to spare
    // on every side for a watch that puts glyphs one off.
    (:test)
    static function theVeilCoversTheBlock(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var scene = new AlwaysOnScene(canvas);
        var row = canvas.getTextWidthInPixels("00", scene.digits);
        var eyes = canvas.getTextWidthInPixels("A", scene.eyes);
        var left = scene.rowX < scene.eyesX ? scene.rowX : scene.eyesX;
        var right = scene.rowX + row > scene.eyesX + eyes ? scene.rowX + row : scene.eyesX + eyes;
        var bottom = scene.minuteY + canvas.getFontHeight(scene.digits);
        Test.assert(scene.veilX + 1 < left);
        Test.assert(scene.veilX + canvas.getTextWidthInPixels("A", scene.veil) > right);
        Test.assert(scene.veilY < scene.hourY);
        Test.assert(scene.veilY + canvas.getFontHeight(scene.veil) > bottom);
        // The rows clear of the eyes by a fifth of the digits' height above and below: the eyes' line
        // holds the eyes (about two fifths of the digits) and both gaps, so it is three quarters of
        // the digits' height and more; with the gaps gone or halved it would be well under that.
        Test.assert(scene.eyesY == scene.hourY + canvas.getFontHeight(scene.digits));
        Test.assert(scene.minuteY == scene.eyesY + canvas.getFontHeight(scene.eyes));
        Test.assert(canvas.getFontHeight(scene.eyes) >= 3 * canvas.getFontHeight(scene.digits) / 4);
        return true;
    }

    // The block is centred, and stands still: every row the face shows, on 24 hours or 12, is as
    // wide as every other, and each digit in it as wide as the next, so no digit moves when
    // another changes. The places themselves are worked out once, whatever the time.
    (:test)
    static function theBlockStandsStill(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var scene = new AlwaysOnScene(canvas);
        var cell = canvas.getTextWidthInPixels("0", scene.digits);
        for (var digit = 0; digit < 10; digit++) {
            Test.assertEqual(canvas.getTextWidthInPixels(digit.format("%d"), scene.digits), cell);
        }
        for (var hour = 0; hour < 24; hour++) {
            for (var h24 = 0; h24 < 2; h24++) {
                var text = Clock.stackedHour(hour, h24 == 1);
                Test.assertMessage(canvas.getTextWidthInPixels(text, scene.digits) == 2 * cell, text);
            }
        }
        for (var minute = 0; minute < 60; minute++) {
            Test.assertEqual(canvas.getTextWidthInPixels(minute.format("%02d"), scene.digits), 2 * cell);
        }
        var width = canvas.getWidth();
        Test.assert((2 * scene.rowX + 2 * cell - width).abs() <= 1);
        Test.assert((2 * scene.eyesX + canvas.getTextWidthInPixels("A", scene.eyes) - width).abs() <= 1);
        Test.assert((2 * scene.veilX + canvas.getTextWidthInPixels("A", scene.veil) - width).abs() <= 1);
        var height = canvas.getHeight();
        Test.assert((scene.hourY + scene.minuteY + canvas.getFontHeight(scene.digits) - height).abs() <= 1);
        return true;
    }

}
