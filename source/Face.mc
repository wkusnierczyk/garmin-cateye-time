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

    private const TICK_COLOUR = 0x4A4540;
    private const NOSE_COLOUR = 0x4A3A36;

    // Null before the first update, since its places are worked out from the screen's Dc, and
    // after a change of the settings.
    private var _scene as Scene? = null;
    private var _casual as CasualBlink = new CasualBlink();
    // Set by the sleep callbacks; inLowPower() has the last word.
    private var _asleep as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        Math.srand(System.getTimer());
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // Always-on is not drawn yet (#4), and nothing may be while the display is off.
        if (inLowPower()) {
            return;
        }
        var scene = _scene;
        if (scene == null) {
            scene = new Scene(Settings.read(), dc);
            _scene = scene;
        }
        drawWoken(dc, scene, System.getClockTime(), Time.now().value());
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

    // The display's own mode, not the callbacks alone: always-on updates can come before
    // onEnterSleep, and a woken scene drawn then has the burn-in protector shut the screen off
    // (wkusnierczyk/garmin-matrix-time#191).
    private function inLowPower() as Boolean {
        return _asleep || System.getDisplayMode() != System.DISPLAY_MODE_HIGH_POWER;
    }

    private function drawWoken(
        dc as Graphics.Dc, scene as Scene, clock as System.ClockTime, now as Number
    ) as Void {
        var settings = scene.settings;

        var lids = Blink.lap(clock.min, clock.sec, settings.lapBlink);
        if (_casual.isShut(now, settings.casualBlink, (Math.rand() % 1000) / 1000.0)) {
            lids = [Blink.SHUT, Blink.SHUT];
        }
        // First, since the lids blacken their cells' corners.
        scene.eyes.draw(dc, lids);

        if (settings.nose) {
            dc.setColor(NOSE_COLOUR, Graphics.COLOR_TRANSPARENT);
            scene.nose.draw(dc, 0, "A");
        }
        if (settings.ticks && !settings.ring) {
            dc.setColor(TICK_COLOUR, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 12; i++) {
                // The one at 12 o'clock is larger.
                scene.ticks.draw(dc, i, i == 0 ? "B" : "A");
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
        dc.setColor(settings.hourColour, Graphics.COLOR_TRANSPARENT);
        scene.hours.draw(dc, hour, slots[hour]);
        dc.setColor(settings.minuteColour, Graphics.COLOR_TRANSPARENT);
        scene.minutes.draw(dc, minute, slots[minute]);
    }

}
