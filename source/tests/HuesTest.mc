using Toybox.Application.Properties;
using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;
using Toybox.Time;
using Toybox.Time.Gregorian;

import Toybox.Lang;


// Adaptive's curve and Changing's week (design/DESIGN.md §5.5; issue #71), Daylight's sunrise and
// sunset, and the irises each colour loads.
(:test)
class HuesTest {

    private static function hm(hour as Number, minute as Number) as Number {
        return hour * 60 + minute;
    }

    // The fallback, 06:00 and 18:00: violet to 05:00, red 05:00 to 07:00, the day from 07:00 to 17:00
    // in seven parts of 85 5/7 minutes, red 17:00 to 19:00, violet from 19:00.
    (:test)
    static function adaptiveFollowsTheFallbacksDay(logger as Test.Logger) as Boolean {
        var rise = Daylight.SUNRISE;
        var day = Daylight.DAYLIGHT;
        var cases = [
            [hm(0, 0), Hues.VIOLET], [hm(4, 59), Hues.VIOLET], [hm(5, 0), Hues.RED], [hm(6, 59), Hues.RED],
            [hm(7, 0), Hues.AMBER], [hm(8, 25), Hues.AMBER], [hm(8, 26), Hues.YELLOW], [hm(9, 52), Hues.GREEN],
            [hm(10, 8), Hues.GREEN], [hm(11, 18), Hues.BLUE], [hm(12, 0), Hues.BLUE], [hm(12, 43), Hues.GREEN],
            [hm(14, 9), Hues.YELLOW], [hm(15, 35), Hues.AMBER], [hm(16, 59), Hues.AMBER], [hm(17, 0), Hues.RED],
            [hm(18, 59), Hues.RED], [hm(19, 0), Hues.VIOLET], [hm(23, 59), Hues.VIOLET]
        ];
        for (var i = 0; i < cases.size(); i++) {
            Test.assertEqualMessage(Hues.adaptive(cases[i][0], rise, day), cases[i][1], "at minute " + cases[i][0]);
        }
        return true;
    }

    // A summer's day far north, sunrise 03:30 and sunset 22:40: the night, and its violet, across
    // midnight; and a sunset after midnight (sunrise 09:00, sunset 00:30) needs nothing of its own.
    (:test)
    static function adaptiveWrapsAtMidnight(logger as Test.Logger) as Boolean {
        var rise = hm(3, 30);
        var day = hm(22, 40) - rise;
        Test.assertEqual(Hues.adaptive(hm(0, 0), rise, day), Hues.VIOLET);
        Test.assertEqual(Hues.adaptive(hm(23, 39), rise, day), Hues.RED);
        Test.assertEqual(Hues.adaptive(hm(23, 40), rise, day), Hues.VIOLET);
        Test.assertEqual(Hues.adaptive(hm(2, 29), rise, day), Hues.VIOLET);
        Test.assertEqual(Hues.adaptive(hm(2, 30), rise, day), Hues.RED);
        Test.assertEqual(Hues.adaptive(hm(13, 5), rise, day), Hues.BLUE);
        rise = hm(9, 0);
        day = hm(24, 30) - rise;
        Test.assertEqual(Hues.adaptive(hm(0, 0), rise, day), Hues.RED);
        Test.assertEqual(Hues.adaptive(hm(1, 29), rise, day), Hues.RED);
        Test.assertEqual(Hues.adaptive(hm(1, 30), rise, day), Hues.VIOLET);
        Test.assertEqual(Hues.adaptive(hm(7, 59), rise, day), Hues.VIOLET);
        Test.assertEqual(Hues.adaptive(hm(8, 0), rise, day), Hues.RED);
        Test.assertEqual(Hues.adaptive(hm(16, 45), rise, day), Hues.BLUE);
        return true;
    }

    // Polar night, a day the sun does not rise: violet all day. Polar day, one it does not set: red
    // for the two hours about midnight, blue at midday. A day shorter than its two red hours: red and
    // violet alone, and no division by nothing.
    (:test)
    static function adaptiveHasPolarDaysAndNights(logger as Test.Logger) as Boolean {
        for (var minute = 0; minute < Hues.MINUTES; minute += 37) {
            Test.assertEqual(Hues.adaptive(minute, 0, 0), Hues.VIOLET);
            var hue = Hues.adaptive(minute, 0, Hues.MINUTES);
            Test.assert(hue != Hues.VIOLET);
            Test.assertEqual(hue == Hues.RED, minute < 60 || minute >= hm(23, 0));
            var short = Hues.adaptive(minute, hm(11, 30), 60);
            Test.assert(short == Hues.RED || short == Hues.VIOLET);
        }
        Test.assertEqual(Hues.adaptive(hm(12, 0), 0, Hues.MINUTES), Hues.BLUE);
        return true;
    }

    // Sunrise and sunset from Weather's moments, on the watch's clock; none of either, polar day in
    // the hemisphere's summer half and polar night in its winter's.
    (:test)
    static function daylightReadsTheMomentsAndTellsPolarDayFromNight(logger as Test.Logger) as Boolean {
        var today = Time.today();
        var rise = today.add(new Time.Duration(hm(7, 15) * 60));
        var set = today.add(new Time.Duration(hm(16, 5) * 60));
        var span = Daylight.spanOf(rise, set, 52.0, 12);
        Test.assertEqual(span[0], hm(7, 15));
        Test.assertEqual(span[1], hm(16, 5) - hm(7, 15));
        // A sunset the watch's clock puts after midnight.
        span = Daylight.spanOf(set, rise, 52.0, 12);
        Test.assertEqual(span[1], Hues.MINUTES - (hm(16, 5) - hm(7, 15)));
        Test.assertEqual(Daylight.spanOf(null, null, 78.2, 6)[1], Hues.MINUTES);
        Test.assertEqual(Daylight.spanOf(null, set, 78.2, 12)[1], 0);
        Test.assertEqual(Daylight.spanOf(rise, null, -75.0, 1)[1], Hues.MINUTES);
        Test.assertEqual(Daylight.spanOf(null, null, -75.0, 7)[1], 0);
        return true;
    }

    // With no position, 06:00 and 18:00; a place works its own out (Weather), and is kept while the
    // day and the place stay; a move of a few metres is the same place.
    (:test)
    static function daylightFallsBackWithoutAPosition(logger as Test.Logger) as Boolean {
        var daylight = new Daylight();
        daylight.update(null, [6, 18, 12]);
        Test.assertEqual(daylight.sunrise, Daylight.SUNRISE);
        Test.assertEqual(daylight.daylight, Daylight.DAYLIGHT);
        Test.assert(Daylight.near(null, null));
        Test.assert(!Daylight.near([59.9f, 10.7f], null));
        Test.assert(Daylight.near([59.9f, 10.7f], [59.95f, 10.65f]));
        Test.assert(!Daylight.near([59.9f, 10.7f], [59.9f, 11.0f]));
        // Oslo in December: a short day, if the watch works it out at all.
        daylight.update([59.91f, 10.75f], [6, 18, 12]);
        Test.assert(daylight.daylight >= 0 && daylight.daylight <= Hues.MINUTES);
        Test.assert(daylight.sunrise >= 0 && daylight.sunrise < Hues.MINUTES);
        return true;
    }

    // Monday red to Saturday violet, Sunday pink; Gregorian counts 1 Sunday to 7 Saturday.
    (:test)
    static function changingHasAHuePerDay(logger as Test.Logger) as Boolean {
        var week = [Hues.PINK, Hues.RED, Hues.AMBER, Hues.YELLOW, Hues.GREEN, Hues.BLUE, Hues.VIOLET];
        for (var day = 1; day <= 7; day++) {
            Test.assertEqual(Hues.weekday(day), week[day - 1]);
        }
        return true;
    }

    // Every colour's irises are of the eyes' cell; a rainbow's differ by pupil, Split's by eye, and on
    // MIP Saturated loads Soft's (no Intensity there).
    (:test)
    static function everyColourLoadsItsIrises(logger as Test.Logger) as Boolean {
        var dc = (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
        var pupils = Glyphs.load(Rez.Fonts.Pupils);
        var width = dc.getTextWidthInPixels("A", pupils);
        var flat = Settings.flatIrises();
        for (var iris = 0; iris < 8; iris++) {
            for (var intensity = 0; intensity < 2; intensity++) {
                var colour = new EyeColour(iris as Eyes.Iris, intensity == 1, flat);
                for (var pupil = 0; pupil < 4; pupil++) {
                    var ids = Eyes.irisesOf(colour, pupil as Eyes.Pupil);
                    for (var eye = 0; eye < 2; eye++) {
                        var bitmap = Toybox.WatchUi.loadResource(ids[eye]) as Graphics.BitmapReference;
                        Test.assertEqualMessage(bitmap.getWidth(), width, "colour " + iris + ", pupil " + pupil);
                    }
                    Test.assertEqual(ids[0] == ids[1], iris != Eyes.SPLIT);
                    if (colour.isRainbow() && pupil > 0) {
                        Test.assert(ids[0] != Eyes.irisesOf(colour, (pupil - 1) as Eyes.Pupil)[0]);
                    }
                }
                // The mirror of the right eye's is the left eye's, its size kept.
                var left = Eyes.mirrored(Toybox.WatchUi.loadResource(Eyes.irisesOf(colour, Eyes.MEDIUM)[0])
                    as Graphics.BitmapReference);
                var buffer = (left as Graphics.BufferedBitmapReference).get() as Graphics.BufferedBitmap;
                Test.assertEqual(buffer.getWidth(), width);
            }
        }
        return true;
    }

    private static function canvas() as Graphics.Dc {
        return (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
    }

    // The face works Adaptive's hue out once a minute, by the clock and the day's sunrise and sunset,
    // and the time's colour follows; within the minute nothing is worked out again.
    (:test)
    static function theFaceFollowsAdaptiveOnceAMinute(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("irisColour");
        Properties.setValue("irisColour", Eyes.ADAPTIVE);
        try {
            var face = new Face();
            face.pinDaylight(Daylight.SUNRISE, Daylight.DAYLIGHT);
            var dc = canvas();
            var clock = System.getClockTime();
            clock.hour = 12;
            clock.min = 0;
            face.draw(dc, null, clock, 1000 * 60);
            var settings = (face.lastScene() as Scene).settings;
            Test.assertEqual(settings.colour.hue, Hues.BLUE);
            clock.hour = 5;
            clock.min = 30;
            face.draw(dc, null, clock, 1000 * 60 + 30);
            Test.assertEqual(settings.colour.hue, Hues.BLUE);
            face.draw(dc, null, clock, 1001 * 60);
            Test.assertEqual(settings.colour.hue, Hues.RED);
            Test.assertEqual(settings.timeColour, settings.colour.colourOf(Hues.RED));
            clock.hour = 23;
            face.draw(dc, null, clock, 1002 * 60);
            Test.assertEqual(settings.colour.hue, Hues.VIOLET);
        } finally {
            Properties.setValue("irisColour", before as Number);
        }
        return true;
    }

    // Changing's hue is the day's: Friday 18 December 2026 blue, Sunday pink.
    (:test)
    static function theFaceFollowsChangingByTheDay(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("irisColour");
        Properties.setValue("irisColour", Eyes.CHANGING);
        try {
            var face = new Face();
            var dc = canvas();
            face.setToday([6, 18, 12]);
            face.draw(dc, null, System.getClockTime(), 1000 * 60);
            var settings = (face.lastScene() as Scene).settings;
            Test.assertEqual(settings.colour.hue, Hues.BLUE);
            face.setToday([1, 20, 12]);
            face.draw(dc, null, System.getClockTime(), 1001 * 60);
            Test.assertEqual(settings.colour.hue, Hues.PINK);
        } finally {
            Properties.setValue("irisColour", before as Number);
        }
        return true;
    }

}
