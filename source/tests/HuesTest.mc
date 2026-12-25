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

    // The position is read when its time comes, and at once after the clock is set back: a read set
    // for 12:05 with the clock put back to 11:00 does not wait 65 minutes (Daylight.due).
    (:test)
    static function aClockSetBackDoesNotDelayTheNextRead(logger as Test.Logger) as Boolean {
        var noon = 1766750400;
        Test.assertMessage(!Daylight.due(noon, noon + Daylight.RETRY), "not before a retry is due");
        Test.assertMessage(!Daylight.due(noon, noon + Daylight.READ), "not before an hourly read is due");
        Test.assertMessage(Daylight.due(noon + Daylight.RETRY, noon + Daylight.RETRY), "when it is due");
        Test.assertMessage(Daylight.due(noon - 3600, noon + Daylight.RETRY), "after the clock is set back an hour");
        Test.assertMessage(Daylight.due(0, 0), "the first read, at once");
        return true;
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

    // Days from the epoch, and their noon in UTC.
    private static const JAN_25 = 20478;
    private static const FEB_25 = 20509;
    private static const MAR_10 = 20522;
    private static const MAR_31 = 20543;
    private static const SEP_30 = 20726;
    private static const OSLO = [59.91f, 10.75f];

    private static function at(day as Number, seconds as Number) as Time.Moment {
        return new Time.Moment(day * Daylight.DAY + seconds);
    }

    // Sunrise and sunset from Weather's moments, on a clock the given offset from UTC; a day with only
    // a sunrise runs to midnight, one with only a sunset from midnight.
    (:test)
    static function daylightReadsTheMomentsOnTheClock(logger as Test.Logger) as Boolean {
        var rise = at(JAN_25, hm(7, 15) * 60);
        var set = at(JAN_25, hm(16, 5) * 60);
        var span = Daylight.spanOf(rise, set, 52.0f, JAN_25, 0);
        Test.assertEqual(span[0], hm(7, 15));
        Test.assertEqual(span[1], hm(16, 5) - hm(7, 15));
        span = Daylight.spanOf(rise, set, 52.0f, JAN_25, 3600);
        Test.assertEqual(span[0], hm(8, 15));
        Test.assertEqual(span[1], hm(16, 5) - hm(7, 15));
        // A sunset the clock puts after midnight: 22:05 UTC at 3 hours ahead.
        span = Daylight.spanOf(rise, at(JAN_25, hm(22, 5) * 60), 52.0f, JAN_25, 3 * 3600);
        Test.assertEqual(span[0], hm(10, 15));
        Test.assertEqual(span[1], hm(22, 5) - hm(7, 15));
        // A clock behind UTC.
        Test.assertEqual(Daylight.minuteOf(at(JAN_25, hm(2, 0) * 60), -5 * 3600), hm(21, 0));
        span = Daylight.spanOf(rise, null, 69.0f, JAN_25, 0);
        Test.assertEqual(span[0], hm(7, 15));
        Test.assertEqual(span[1], Hues.MINUTES - hm(7, 15));
        span = Daylight.spanOf(null, set, 69.0f, JAN_25, 0);
        Test.assertEqual(span[0], 0);
        Test.assertEqual(span[1], hm(16, 5));
        return true;
    }

    // Neither a sunrise nor a sunset: polar day or night by the sun's altitude at noon, not by the
    // month. Near the poles the seasons turn at the equinoxes: on 31 March 89 degrees north has the sun
    // all day and 89 south none; on 30 September the other way; on 10 March the north is still dark.
    (:test)
    static function daylightTellsPolarDayFromNightByTheSun(logger as Test.Logger) as Boolean {
        Test.assertEqual(Daylight.spanOf(null, null, 89.0f, MAR_31, 0)[1], Hues.MINUTES);
        Test.assertEqual(Daylight.spanOf(null, null, -89.0f, MAR_31, 0)[1], 0);
        Test.assertEqual(Daylight.spanOf(null, null, 89.0f, SEP_30, 0)[1], 0);
        Test.assertEqual(Daylight.spanOf(null, null, -89.0f, SEP_30, 0)[1], Hues.MINUTES);
        Test.assertEqual(Daylight.spanOf(null, null, 89.0f, MAR_10, 0)[1], 0);
        Test.assert(Daylight.polarDay(78.0f, 20625));
        Test.assert(!Daylight.polarDay(78.0f, 20808));
        Test.assert(Daylight.polarDay(-78.0f, 20808));
        return true;
    }

    // The watch's clock and Daylight's arithmetic agree on the minute of the day.
    (:test)
    static function daylightsMinuteIsTheClocks(logger as Test.Logger) as Boolean {
        var clock = System.getClockTime();
        var now = Time.now().value();
        var minute = Daylight.minuteOf(new Time.Moment(now), clock.timeZoneOffset);
        var shown = clock.hour * 60 + clock.min;
        Test.assert(minute == shown || minute == (shown + 1) % Hues.MINUTES);
        return true;
    }

    // With no position, 06:00 and 18:00. At one place, a change of the clock's offset (a time zone, a
    // summer time) moves sunrise on the clock, the daylight kept; and the 25th of February is not the
    // 25th of January: the date is the whole date.
    (:test)
    static function daylightFollowsTheOffsetAndTheDate(logger as Test.Logger) as Boolean {
        var daylight = new Daylight();
        daylight.update(null, JAN_25 * Daylight.DAY + 43200, 3600);
        Test.assertEqual(daylight.sunrise, Daylight.SUNRISE);
        Test.assertEqual(daylight.daylight, Daylight.DAYLIGHT);
        Test.assert(Daylight.near(null, null));
        Test.assert(!Daylight.near(OSLO, null));
        Test.assert(Daylight.near(OSLO, [59.95f, 10.7f]));
        Test.assert(!Daylight.near(OSLO, [59.91f, 11.0f]));
        daylight.update(OSLO, JAN_25 * Daylight.DAY + 43200, 3600);
        var rise = daylight.sunrise;
        var january = daylight.daylight;
        // Oslo in late January: sunrise a little before 09:00 on Oslo's winter clock, under 8 hours of day.
        Test.assert(rise > hm(8, 0) && rise < hm(9, 30));
        Test.assert(january > hm(6, 30) && january < hm(8, 30));
        daylight.update(OSLO, JAN_25 * Daylight.DAY + 43200, 3 * 3600);
        Test.assertEqual(daylight.sunrise, rise + 120);
        Test.assertEqual(daylight.daylight, january);
        daylight.update(OSLO, FEB_25 * Daylight.DAY + 43200, 3600);
        Test.assert(daylight.daylight > january + 120);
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
                Test.assertEqual(left.getWidth(), width);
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
            // The eyes draw the new hue's irises, not the old ones.
            Test.assertMessage(irisesAre(face, Hues.RED), "red irises after the change");
            clock.hour = 23;
            face.draw(dc, null, clock, 1002 * 60);
            Test.assertEqual(settings.colour.hue, Hues.VIOLET);
            Test.assertMessage(irisesAre(face, Hues.VIOLET), "violet irises after the change");
            // In always-on the hue follows for the time and always-on's eyes, but the awake irises,
            // hidden, load again only at the next awake update.
            face.setBurnIn(true);
            face.onEnterSleep();
            clock.hour = 5;
            face.draw(dc, null, clock, 1003 * 60);
            Test.assertEqual(settings.colour.hue, Hues.RED);
            Test.assertMessage(irisesAre(face, Hues.VIOLET), "no reload while always-on shows");
            face.onExitSleep();
            face.draw(dc, null, clock, 1003 * 60 + 1);
            Test.assertMessage(irisesAre(face, Hues.RED), "red irises on waking");
        } finally {
            Properties.setValue("irisColour", before as Number);
        }
        return true;
    }

    // Whether the face's eyes have the irises of a hue loaded, at its settings' intensity.
    private static function irisesAre(face as Face, hue as Hues.Hue) as Boolean {
        var settings = (face.lastScene() as Scene).settings;
        var colour = new EyeColour(settings.iris, settings.saturated, settings.colour.flat);
        colour.hue = hue;
        var want = Eyes.irisesOf(colour, settings.pupil);
        var got = (face.lastScene() as Scene).eyes.loadedIrises();
        return got != null && got[0] == want[0] && got[1] == want[1];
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
