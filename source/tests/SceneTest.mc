using Toybox.Application.Properties;
using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


(:test)
class SceneTest {

    private static function chosen(paws as Boolean) as Array<Number> {
        var options = Options.all();
        var values = [] as Array<Number>;
        for (var i = 0; i < options.size(); i++) {
            values.add(options[i].fallback);
        }
        values[0] = paws ? 1 : 0;
        return values;
    }

    private static function dc() as Graphics.Dc {
        return (Graphics.createBufferedBitmap({ :width => 16, :height => 16 }).get()
            as Graphics.BufferedBitmap).getDc();
    }

    // With the seconds paws on, the scene has the trail: its font, its 60 places and a colour
    // for every print that shows, 59 on the 60 s trail. On a screen with no paws (below 280 px,
    // issue #61) it has none, whatever the setting says.
    (:test)
    static function thePawsOnHaveTheTrail(logger as Test.Logger) as Boolean {
        var scene = new Scene(new Settings(chosen(true)), dc());
        if (!Settings.pawsOnScreen()) {
            Test.assert(scene.prints == null);
            Test.assertEqual(scene.slots.size(), 0);
            Test.assertEqual(scene.shades.size(), 0);
            return true;
        }
        Test.assert(scene.prints != null);
        Test.assertEqual(scene.slots.size(), Trail.SLOTS);
        Test.assertEqual(scene.shades.size(), 59);
        return true;
    }

    // The screens with paws are those of 280 px and wider, as the artwork has them
    // (tools/make-artwork.py, PAWS_SIDE): no paws on the MIP watches at 218, 240 and 260 px.
    (:test)
    static function thePawsAreOnEveryScreenFrom280Px(logger as Test.Logger) as Boolean {
        var width = System.getDeviceSettings().screenWidth;
        logger.debug("screen " + width + " px, paws " + Settings.pawsOnScreen());
        Test.assertEqual(Settings.pawsOnScreen(), width >= 280);
        return true;
    }

    // With them off, none of it is loaded or worked out, and the update draws no print: the
    // trail's loop has no prints to draw and no shades to go through.
    (:test)
    static function thePawsOffHaveNoTrail(logger as Test.Logger) as Boolean {
        var scene = new Scene(new Settings(chosen(false)), dc());
        Test.assert(scene.prints == null);
        Test.assertEqual(scene.slots.size(), 0);
        Test.assertEqual(scene.shades.size(), 0);
        // The rest of the face is there.
        Test.assert(scene.ticks != null && scene.nose != null && scene.eyes != null);
        return true;
    }

    // The face draws an update with the paws off, and on again: the scene is made from the stored
    // setting, and made again after the change, so the paws come back without a restart.
    (:test)
    static function theFaceDrawsWithThePawsOffAndOn(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("secondsPaws");
        try {
            var face = new Face();
            var canvas = dc();
            Properties.setValue("secondsPaws", false);
            face.settingsChanged();
            face.onUpdate(canvas);
            Test.assert((face.lastScene() as Scene).prints == null);
            Properties.setValue("secondsPaws", true);
            face.settingsChanged();
            face.onUpdate(canvas);
            Test.assertEqual((face.lastScene() as Scene).prints != null, Settings.pawsOnScreen());
        } finally {
            Properties.setValue("secondsPaws", before as Boolean);
        }
        return true;
    }

    // Always-on's fonts are loaded at its first update, once: the scene keeps them.
    (:test)
    static function theAlwaysOnSceneIsMadeOnce(logger as Test.Logger) as Boolean {
        var canvas = dc();
        var scene = new Scene(new Settings(chosen(true)), canvas);
        Test.assert(scene.alwaysOn(canvas) == scene.alwaysOn(canvas));
        return true;
    }

    // The face draws an always-on update, asleep, and an awake one after: a smoke test of the whole
    // always-on path (the scene, its fonts, the drawing) on every device; the layout is AlwaysOnTest's.
    (:test)
    static function theFaceDrawsAlwaysOn(logger as Test.Logger) as Boolean {
        var face = new Face();
        // As on an AMOLED screen, whatever screen the tests run on.
        face.setBurnIn(true);
        var canvas = dc();
        face.onEnterSleep();
        face.onUpdate(canvas);
        Test.assert((face.lastScene() as Scene).madeAlwaysOn());
        face.onExitSleep();
        face.onUpdate(canvas);
        return true;
    }

    private static function at(minute as Number, second as Number) as System.ClockTime {
        var clock = System.getClockTime();
        clock.hour = 10;
        clock.min = minute;
        clock.sec = second;
        return clock;
    }

    private static function lids(face as Face) as String {
        var drawn = face.lastLids();
        return drawn == null ? "none" : drawn[0] + "," + drawn[1];
    }

    // On a screen that cannot burn in (MIP, issue #61), low power draws the awake face through Face:
    // the eyes open at :00 and :01, where the lap blink, set to Full, shuts them awake; always-on's
    // scene never made; the trail as awake, where the screen has paws. On a screen that can burn in,
    // the same moments draw always-on, and no eyes of the awake face.
    (:test)
    static function lowPowerOnMipDrawsTheAwakeFace(logger as Test.Logger) as Boolean {
        var keys = ["secondsPaws", "lapBlink", "casualBlink"];
        var before = [] as Array<Properties.ValueType>;
        for (var i = 0; i < keys.size(); i++) {
            before.add(Properties.getValue(keys[i]));
        }
        try {
            // The paws on, the lap blink Full, no casual blink: the lids are the lap blink's alone.
            Properties.setValue("secondsPaws", true);
            Properties.setValue("lapBlink", 1);
            Properties.setValue("casualBlink", 0);
            var canvas = dc();
            var mode = Face.displayMode();
            var face = new Face();
            face.setBurnIn(false);

            // Awake, the minute's blink shuts the right eye, the hour's both.
            face.draw(canvas, mode, at(7, 0), null);
            Test.assertEqual(lids(face), "0,2");
            face.draw(canvas, mode, at(0, 1), null);
            Test.assertEqual(lids(face), "2,2");

            // In low power the same moments draw the awake face with the eyes open.
            face.onEnterSleep();
            face.draw(canvas, mode, at(7, 0), null);
            Test.assertEqual(lids(face), "0,0");
            face.draw(canvas, mode, at(0, 1), null);
            Test.assertEqual(lids(face), "0,0");
            face.draw(canvas, mode, at(23, 37), null);
            Test.assertEqual(lids(face), "0,0");
            var scene = face.lastScene() as Scene;
            Test.assert(!scene.madeAlwaysOn());
            Test.assertEqual(scene.prints != null, Settings.pawsOnScreen());

            // Awake again, the blinks are back.
            face.onExitSleep();
            face.draw(canvas, mode, at(7, 1), null);
            Test.assertEqual(lids(face), "0,2");

            // On AMOLED, low power is always-on.
            var amoled = new Face();
            amoled.setBurnIn(true);
            amoled.onEnterSleep();
            amoled.draw(canvas, mode, at(7, 0), null);
            Test.assertEqual(lids(amoled), "none");
            Test.assert((amoled.lastScene() as Scene).madeAlwaysOn());

            // And with the display off, nothing.
            face.draw(canvas, System.DISPLAY_MODE_OFF, at(7, 0), null);
            Test.assertEqual(lids(face), "none");
        } finally {
            for (var i = 0; i < keys.size(); i++) {
                Properties.setValue(keys[i], before[i]);
            }
        }
        return true;
    }

    private static function remember(keys as Array<String>) as Array<Properties.ValueType> {
        var before = [] as Array<Properties.ValueType>;
        for (var i = 0; i < keys.size(); i++) {
            before.add(Properties.getValue(keys[i]));
        }
        return before;
    }

    private static function restore(keys as Array<String>, before as Array<Properties.ValueType>) as Void {
        for (var i = 0; i < keys.size(); i++) {
            Properties.setValue(keys[i], before[i]);
        }
    }

    // A wrist raise (onExitSleep) blinks the eyes once, half shut as a casual blink, in the first
    // second awake (issue #23): through the face, on AMOLED, whose low power is always-on. Starting
    // the face is no wake; a second drawn twice blinks twice; the next casual blink is a whole gap
    // away, at 30 s at least 18 s; an eye the lap blink, set to Full, holds shut stays shut; the wake
    // waits through low power drawn after it, and through the display off; Casual blink Off, none.
    (:test)
    static function aWristRaiseBlinksOnce(logger as Test.Logger) as Boolean {
        var keys = ["lapBlink", "casualBlink"];
        var before = remember(keys);
        try {
            Properties.setValue("lapBlink", 1);
            Properties.setValue("casualBlink", 5);
            var canvas = dc();
            var mode = Face.displayMode();
            var face = new Face();
            face.setBurnIn(true);

            face.draw(canvas, mode, at(7, 30), 1000);
            Test.assertEqualMessage(lids(face), "0,0", "starting the face");
            face.onEnterSleep();
            face.draw(canvas, mode, at(7, 31), 1001);
            Test.assertEqual(lids(face), "none");

            face.onExitSleep();
            face.draw(canvas, mode, at(9, 10), 1100);
            Test.assertEqualMessage(lids(face), "1,1", "the wake blink");
            face.draw(canvas, mode, at(9, 10), 1100);
            Test.assertEqualMessage(lids(face), "1,1", "the same second drawn again");
            for (var now = 1101; now < 1118; now++) {
                face.draw(canvas, mode, at(9, 10 + now - 1100), now);
                Test.assertEqualMessage(lids(face), "0,0", "at " + now);
            }

            // At a new minute, the right eye shut by the lap blink stays shut.
            face.onEnterSleep();
            face.onExitSleep();
            face.draw(canvas, mode, at(12, 0), 2000);
            Test.assertEqual(lids(face), "1,2");

            // Low power and the display off after the wake draw no eyes, and the wake blink waits.
            face.onEnterSleep();
            face.onExitSleep();
            face.draw(canvas, System.DISPLAY_MODE_LOW_POWER, at(14, 20), 3000);
            Test.assertEqual(lids(face), "none");
            face.draw(canvas, System.DISPLAY_MODE_OFF, at(14, 21), 3001);
            Test.assertEqual(lids(face), "none");
            face.draw(canvas, mode, at(14, 22), 3002);
            Test.assertEqual(lids(face), "1,1");

            // Casual blink Off: no wake blink.
            Properties.setValue("casualBlink", 0);
            face.settingsChanged();
            face.onEnterSleep();
            face.onExitSleep();
            face.draw(canvas, mode, at(18, 30), 5000);
            Test.assertEqual(lids(face), "0,0");
        } finally {
            restore(keys, before);
        }
        return true;
    }

    // On MIP (issue #61) leaving low power is the same wake: low power draws the awake face with the
    // eyes open, the lap blink at :00 and :01 included, and the first awake update after onExitSleep
    // blinks, the lap blink's shut right eye staying shut; low power after it has the eyes open again.
    (:test)
    static function aWristRaiseOnMipBlinksOnce(logger as Test.Logger) as Boolean {
        var keys = ["lapBlink", "casualBlink"];
        var before = remember(keys);
        try {
            Properties.setValue("lapBlink", 1);
            Properties.setValue("casualBlink", 5);
            var canvas = dc();
            var mode = Face.displayMode();
            var face = new Face();
            face.setBurnIn(false);

            face.onEnterSleep();
            face.draw(canvas, mode, at(7, 0), 1000);
            Test.assertEqual(lids(face), "0,0");
            face.draw(canvas, mode, at(8, 0), 1060);
            Test.assertEqual(lids(face), "0,0");

            face.onExitSleep();
            face.draw(canvas, mode, at(8, 1), 1061);
            Test.assertEqualMessage(lids(face), "1,2", "the wake blink over the minute's");
            face.draw(canvas, mode, at(8, 2), 1062);
            Test.assertEqual(lids(face), "0,0");

            face.onEnterSleep();
            face.draw(canvas, mode, at(9, 0), 1120);
            Test.assertEqualMessage(lids(face), "0,0", "resting again");
        } finally {
            restore(keys, before);
        }
        return true;
    }

    private static function dated(face as Face) as String {
        var drawn = face.lastDate();
        return drawn == null ? "none" : drawn;
    }

    // The date (§4.5), through the face: drawn awake, Sat 19 Dec; written again at the next minute,
    // so the new day shows from midnight's minute on; not in always-on; in MIP's low power, which is
    // the awake face, and new there at its next update, a minute on; none with the Date setting off,
    // and its font not loaded; none with the display off.
    (:test)
    static function theDateIsDrawnAwakeAndNewAtMidnight(logger as Test.Logger) as Boolean {
        var keys = ["date", "casualBlink"];
        var before = remember(keys);
        try {
            Properties.setValue("date", true);
            Properties.setValue("casualBlink", 0);
            var canvas = dc();
            var mode = Face.displayMode();
            var face = new Face();
            face.setBurnIn(true);
            // The last two seconds of minute 1000 from the epoch, then the next minute's first, as if
            // midnight came between them: the date is new with the minute (the clock plays no part).
            var lastMinute = 1000 * 60;
            face.setToday([7, 19, 12]);
            face.draw(canvas, mode, at(59, 58), lastMinute + 58);
            Test.assert((face.lastScene() as Scene).dateFont != null);
            Test.assertEqual(dated(face), "Sat 19 Dec");
            face.setToday([1, 20, 12]);
            face.draw(canvas, mode, at(59, 59), lastMinute + 59);
            Test.assertEqualMessage(dated(face), "Sat 19 Dec", "written once a minute");
            face.draw(canvas, mode, at(0, 0), lastMinute + 60);
            Test.assertEqualMessage(dated(face), "Sun 20 Dec", "the new day at midnight");

            // Always-on, on AMOLED: no date.
            face.onEnterSleep();
            face.draw(canvas, mode, at(5, 0), lastMinute + 300);
            Test.assertEqual(dated(face), "none");

            // MIP's low power draws the awake face, the date with it, new at its next update.
            var mip = new Face();
            mip.setBurnIn(false);
            mip.setToday([7, 19, 12]);
            mip.onEnterSleep();
            mip.draw(canvas, mode, at(59, 0), lastMinute);
            Test.assertEqual(dated(mip), "Sat 19 Dec");
            mip.setToday([1, 20, 12]);
            mip.draw(canvas, mode, at(0, 0), lastMinute + 60);
            Test.assertEqualMessage(dated(mip), "Sun 20 Dec", "the new day in low power");

            // And with the display off, nothing.
            mip.draw(canvas, System.DISPLAY_MODE_OFF, at(1, 0), lastMinute + 120);
            Test.assertEqual(dated(mip), "none");

            // The Date setting off: none, and no font loaded; on again, back.
            Properties.setValue("date", false);
            face.settingsChanged();
            face.onExitSleep();
            face.draw(canvas, mode, at(6, 0), lastMinute + 360);
            Test.assert((face.lastScene() as Scene).dateFont == null);
            Test.assertEqual(dated(face), "none");
            Properties.setValue("date", true);
            face.settingsChanged();
            face.draw(canvas, mode, at(6, 1), lastMinute + 361);
            Test.assertEqual(dated(face), "Sun 20 Dec");

            // Today's own date, with none given.
            face.setToday(null);
            face.draw(canvas, mode, null, null);
            var today = Now.today();
            Test.assertEqual(dated(face), Clock.date(today[0], today[1], today[2]));
        } finally {
            restore(keys, before);
        }
        return true;
    }

    private static function timed(face as Face) as String {
        var drawn = face.lastTime();
        return drawn == null ? "none" : drawn;
    }

    // The Time setting (issue #66), through the face: on, the awake face draws the time under the
    // nose; off, none, and the Digits font not loaded, while the eyes and the date (§4.5) are drawn
    // as before; always-on on AMOLED keeps its eyes and time whatever the setting (§10); on MIP, low
    // power is the awake face, so it has no time either; on again, the time is back.
    (:test)
    static function theTimeOffShowsJustTheEyes(logger as Test.Logger) as Boolean {
        var keys = ["time", "date", "casualBlink", "lapBlink"];
        var before = remember(keys);
        try {
            Properties.setValue("time", true);
            Properties.setValue("date", true);
            Properties.setValue("casualBlink", 0);
            Properties.setValue("lapBlink", 0);
            var canvas = dc();
            var mode = Face.displayMode();
            var face = new Face();
            face.setBurnIn(true);
            face.setToday([7, 19, 12]);

            // On, the default: the time under the nose, its font loaded.
            face.draw(canvas, mode, at(8, 30), 1000);
            Test.assert((face.lastScene() as Scene).digits != null);
            Test.assertEqual(timed(face), "10:08");

            // Off: no time and no font; the eyes and the date as before.
            Properties.setValue("time", false);
            face.settingsChanged();
            face.draw(canvas, mode, at(8, 31), 1001);
            Test.assert((face.lastScene() as Scene).digits == null);
            Test.assertEqual(timed(face), "none");
            Test.assertEqual(lids(face), "0,0");
            Test.assertEqual(dated(face), "Sat 19 Dec");

            // Always-on on AMOLED: the eyes and the time, its own font loaded, whatever the setting.
            face.onEnterSleep();
            face.draw(canvas, mode, at(9, 0), 1020);
            var scene = face.lastScene() as Scene;
            Test.assert(scene.madeAlwaysOn());
            Test.assert(scene.alwaysOn(canvas).digits != null);
            Test.assertEqual(lids(face), "none");

            // MIP's low power is the awake face: no time there either, the date and the eyes drawn.
            var mip = new Face();
            mip.setBurnIn(false);
            mip.setToday([7, 19, 12]);
            mip.onEnterSleep();
            mip.draw(canvas, mode, at(9, 0), 1020);
            Test.assertEqual(timed(mip), "none");
            Test.assertEqual(lids(mip), "0,0");
            Test.assertEqual(dated(mip), "Sat 19 Dec");
            Test.assert(!(mip.lastScene() as Scene).madeAlwaysOn());

            // On again: the time is back, awake and in MIP's low power.
            Properties.setValue("time", true);
            face.settingsChanged();
            face.onExitSleep();
            face.draw(canvas, mode, at(10, 5), 1080);
            Test.assertEqual(timed(face), "10:10");
            mip.settingsChanged();
            mip.draw(canvas, mode, at(10, 0), 1080);
            Test.assertEqual(timed(mip), "10:10");

            // And with the display off, nothing.
            mip.draw(canvas, System.DISPLAY_MODE_OFF, at(11, 0), 1140);
            Test.assertEqual(timed(mip), "none");
        } finally {
            restore(keys, before);
        }
        return true;
    }

    // The screen the face runs on says whether it can burn in: AMOLED's can, MIP's cannot.
    (:test)
    static function theFaceAsksTheScreenAboutBurnIn(logger as Test.Logger) as Boolean {
        var amoled = System.getDeviceSettings().requiresBurnInProtection;
        logger.debug("requiresBurnInProtection " + amoled);
        var face = new Face();
        var canvas = dc();
        face.onEnterSleep();
        face.onUpdate(canvas);
        Test.assertEqual((face.lastScene() as Scene).madeAlwaysOn(), amoled);
        return true;
    }

    // A change of Eyes, Pupils or Time colour, on the phone or the watch (App.onSettingsChanged),
    // shows at the next always-on update: the scene, and its always-on scene with it, is made again.
    (:test)
    static function alwaysOnFollowsAChangeOfTheSettings(logger as Test.Logger) as Boolean {
        var keys = ["eyeOpenness", "pupil", "timeColour"];
        var before = [] as Array<Number>;
        for (var i = 0; i < keys.size(); i++) {
            before.add(Properties.getValue(keys[i]) as Number);
        }
        try {
            var face = new Face();
            var canvas = dc();
            face.onEnterSleep();
            var cases = [[0, 0, 1, "A", "E"], [2, 3, 0, "C", "H"]];
            for (var k = 0; k < cases.size(); k++) {
                for (var i = 0; i < keys.size(); i++) {
                    Properties.setValue(keys[i], cases[k][i] as Number);
                }
                face.settingsChanged();
                face.onUpdate(canvas);
                var scene = face.lastScene() as Scene;
                var alwaysOn = scene.alwaysOn(canvas);
                Test.assertEqual(alwaysOn.fill, cases[k][3]);
                Test.assertEqual(alwaysOn.pupils, cases[k][4]);
                Test.assertEqual(alwaysOn.digitsColour,
                    cases[k][2] == 1 ? AlwaysOnScene.GREY : Settings.IRIS_MIDDLES[scene.settings.iris]);
            }
        } finally {
            for (var i = 0; i < keys.size(); i++) {
                Properties.setValue(keys[i], before[i]);
            }
        }
        return true;
    }

}
