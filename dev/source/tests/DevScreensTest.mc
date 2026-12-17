using Toybox.Graphics;
using Toybox.Math;
using Toybox.System;
using Toybox.Test;
using Toybox.Time;

import Toybox.Lang;


// The measurements screens, with figures as wide as a day can make them: every line of every
// screen inside the screen, round or rectangular, and the summary line built without an error.
(:test)
class DevScreensTest {

    // Five-digit counts, four-digit times and rates (ten hours of measurement): wider than a
    // day's.
    private static function widest() as Void {
        var perf = DevPerf.empty();
        for (var h = 0; h < DevPerf.HISTS; h++) {
            var at = h * DevPerf.SIZE;
            DevPerf.set(perf, at + 4 * DevPerf.bucket(1500), 4, 99999);
            DevPerf.set(perf, at + DevPerf.MAX, 4, 9999);
            DevPerf.set(perf, at + DevPerf.SUM, 4, 99999 * 999);
        }
        Dev.perf = perf;
        Dev.state = [Time.now().value() - 36000, 1000, 1000, 1000, 99999, 9999, 999, 131072, 131072, 0, 9999, 0]
            as Array<Number>;
    }

    private static function restore() as Void {
        Dev.perf = DevPerf.empty();
        Dev.state = Dev.fresh(Time.now().value(), 0);
    }

    // The lines are centred on the whole screen, as DevScreens.onUpdate draws them: on a round
    // screen a line has the circle's chord at its edge farther from the middle, on a rectangular
    // one the screen's width.
    (:test)
    static function everyLineFitsTheScreen(logger as Test.Logger) as Boolean {
        widest();
        try {
            var settings = System.getDeviceSettings();
            var w = settings.screenWidth;
            var h = settings.screenHeight;
            var round = settings.screenShape == System.SCREEN_SHAPE_ROUND;
            var bitmap = Graphics.createBufferedBitmap({ :width => w, :height => h }).get()
                as Graphics.BufferedBitmap;
            var dc = bitmap.getDc();
            var font = Graphics.FONT_XTINY;
            var height = dc.getFontHeight(font);
            var r = w / 2.0;
            for (var screen = 0; screen < DevScreens.COUNT; screen++) {
                var lines = DevScreens.lines(screen);
                var top = (h - lines.size() * height) / 2;
                Test.assertMessage(top >= 0, "screen " + (screen + 1) + " is taller than the screen");
                for (var i = 0; i < lines.size(); i++) {
                    var room = w.toFloat();
                    if (round) {
                        // The line's edge farther from the middle, where the screen is narrowest.
                        var a = (top + i * height - h / 2.0).abs();
                        var b = (top + (i + 1) * height - h / 2.0).abs();
                        var dy = a > b ? a : b;
                        room = dy < r ? 2 * Math.sqrt(r * r - dy * dy) : 0;
                    }
                    var width = dc.getTextWidthInPixels(lines[i], font);
                    Test.assertMessage(width <= room,
                        "screen " + (screen + 1) + " line " + (i + 1) + " \"" + lines[i] + "\" is " + width
                            + " px wide, with " + room.toNumber() + " px of the " + w + " x " + h
                            + " screen there");
                }
            }
        } finally {
            restore();
        }
        return true;
    }

    (:test)
    static function theSummaryIsLogged(logger as Test.Logger) as Boolean {
        widest();
        try {
            Dev.summary();
            Test.assertEqual(Dev.brief(DevPerf.AWAKE), "99999/1535/1535/9999/999");
        } finally {
            restore();
        }
        return true;
    }

}
