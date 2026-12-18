using Toybox.Graphics;
using Toybox.Math;
using Toybox.System;
using Toybox.Time;
using Toybox.WatchUi;

import Toybox.Lang;


// The watch face's view. Named after its role rather than View: a class extending an app's own
// View overflows the stack in its initialiser (wkusnierczyk/garmin-heartrate-time#33).
//
// The whole scene is drawn at every update, since every print on the trail fades a little each
// second. What does not change from one second to the next is in a Scene, prepared once.
class Face extends WatchUi.WatchFace {

    private const TICK_COLOUR = 0xB8AEA0;
    // The ticks' glyphs, one per hour from 12 o'clock, each turned to its hour.
    private const TICK_GLYPHS = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L"] as Array<String>;
    private const NOSE_COLOUR = 0x4A3A36;

    // Null before the first update, since its places are worked out from the screen's Dc, and
    // after a change of the settings.
    private var _scene as Scene? = null;
    private var _casual as CasualBlink = new CasualBlink();
    // Set by the sleep callbacks; onUpdate asks the display besides.
    private var _asleep as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        Math.srand(System.getTimer());
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // Updates come while the display is off too, and what they draw is shown
        // (wkusnierczyk/garmin-matrix-time#212): the watch's sleep mode is to stay dark.
        var mode = displayMode();
        if (mode == System.DISPLAY_MODE_OFF) {
            return;
        }
        var scene = _scene;
        if (scene == null) {
            scene = new Scene(Settings.read(), dc);
            _scene = scene;
        }
        var clock = System.getClockTime();
        // The display's own mode, not the callbacks alone: always-on updates can come before
        // onEnterSleep, and a woken scene drawn then has the burn-in protector shut the screen
        // off (wkusnierczyk/garmin-matrix-time#191).
        if (_asleep || (mode != null && mode != System.DISPLAY_MODE_HIGH_POWER)) {
            drawAlwaysOn(dc, scene, clock);
        } else {
            drawWoken(dc, scene, clock, Time.now().value());
        }
    }

    // The display's mode, or null where the watch cannot tell it. Not every watch has
    // System.getDisplayMode, whatever its API level: the fenix 7X (Connect IQ 5.2) has none, and
    // asking crashes the face (issue #22). Without it, the sleep callbacks alone tell the scenes
    // apart.
    static function displayMode() as System.DisplayMode? {
        return (System has :getDisplayMode) ? System.getDisplayMode() : null;
    }

    // The settings are read again, and the scene made, at the next update.
    function settingsChanged() as Void {
        _scene = null;
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    // The least that tells the time, until always-on has a design of its own: the hour and the
    // minute paws alone, behind the checkerboard.
    private function drawAlwaysOn(dc as Graphics.Dc, scene as Scene, clock as System.ClockTime) as Void {
        var hour = Trail.hourSlot(clock.hour, clock.min);
        drawHands(dc, scene, hour, clock.min);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        veil(dc, scene, scene.hours.middle(hour), clock.min);
        veil(dc, scene, scene.minutes.middle(clock.min), clock.min);
    }

    private function veil(
        dc as Graphics.Dc, scene as Scene, middle as [Number, Number], minute as Number
    ) as Void {
        var size = dc.getFontHeight(scene.veil);
        var x = middle[0] - size / 2;
        var y = middle[1] - size / 2;
        dc.drawText(AlwaysOn.start(x, y, minute), y, scene.veil, "A", Graphics.TEXT_JUSTIFY_LEFT);
    }

    // The minute paw over the hour paw (§4.2).
    private function drawHands(dc as Graphics.Dc, scene as Scene, hour as Number, minute as Number) as Void {
        dc.setColor(scene.settings.hourColour, Graphics.COLOR_TRANSPARENT);
        scene.hours.draw(dc, hour, scene.slots[hour]);
        dc.setColor(scene.settings.minuteColour, Graphics.COLOR_TRANSPARENT);
        scene.minutes.draw(dc, minute, scene.slots[minute]);
    }

    private function drawWoken(
        dc as Graphics.Dc, scene as Scene, clock as System.ClockTime, now as Number
    ) as Void {
        var settings = scene.settings;

        var lids = Blink.lap(clock.min, clock.sec, settings.lapBlink);
        if (_casual.blinks(now, settings.casualBlink, (Math.rand() % 1000) / 1000.0)) {
            lids = Blink.casual(lids);
        }
        // First, since the lids blacken their cells' corners.
        scene.eyes.draw(dc, lids);

        if (settings.nose) {
            dc.setColor(NOSE_COLOUR, Graphics.COLOR_TRANSPARENT);
            scene.nose.draw(dc, 0, "A");
        }
        // At the rim, under the trail and the paws: the minute paw covers a tick's inner end on a
        // 5-minute mark (§3.1, §4.3).
        if (settings.ticks) {
            dc.setColor(TICK_COLOUR, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 12; i++) {
                scene.ticks.draw(dc, i, TICK_GLYPHS[i]);
            }
        }

        // Back to front: the trail, its newest print, the hour paw, the minute paw (§4.2).
        var hour = Trail.hourSlot(clock.hour, clock.min);
        var minute = clock.min;
        var prints = scene.prints;
        var shades = scene.shades;
        var slots = scene.slots;
        for (var age = shades.size() - 1; age >= 0; age--) {
            var slot = Trail.slotOf(clock.sec, age);
            // On the trail the hour and the minute take the place of a print, except the newest.
            if (age > 0 && !settings.ring && (slot == hour || slot == minute)) {
                continue;
            }
            dc.setColor(shades[age], Graphics.COLOR_TRANSPARENT);
            prints.draw(dc, slot, slots[slot]);
        }
        drawHands(dc, scene, hour, minute);
    }

}
