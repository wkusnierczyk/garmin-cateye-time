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
    // for every print that shows, 59 on the 60 s trail.
    (:test)
    static function thePawsOnHaveTheTrail(logger as Test.Logger) as Boolean {
        var scene = new Scene(new Settings(chosen(true)), dc());
        Test.assert(scene.prints != null);
        Test.assertEqual(scene.slots.size(), Trail.SLOTS);
        Test.assertEqual(scene.shades.size(), 59);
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
            Test.assert((face.lastScene() as Scene).prints != null);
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

    // On a screen that cannot burn in (MIP, issue #61), low power draws the awake face: always-on's
    // scene is never made, nor its fonts loaded, and the trail is drawn as awake. The eyes' lids are
    // Blink.at's (BlinkTest).
    (:test)
    static function lowPowerOnMipDrawsTheAwakeFace(logger as Test.Logger) as Boolean {
        var before = Properties.getValue("secondsPaws");
        try {
            Properties.setValue("secondsPaws", true);
            var face = new Face();
            face.setBurnIn(false);
            var canvas = dc();
            face.onEnterSleep();
            face.onUpdate(canvas);
            var scene = face.lastScene() as Scene;
            Test.assert(!scene.madeAlwaysOn());
            Test.assert(scene.prints != null);
            face.onExitSleep();
            face.onUpdate(canvas);
            face.onEnterSleep();
            face.onUpdate(canvas);
            Test.assert(!(face.lastScene() as Scene).madeAlwaysOn());
        } finally {
            Properties.setValue("secondsPaws", before as Boolean);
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
