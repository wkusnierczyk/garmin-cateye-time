using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

import Toybox.Lang;


// The development build's face: the face itself, every update timed (Dev, DevPerf). It draws
// nothing of its own, awake or in always-on: a label under the nose disturbed the face on the
// wrist; the face list's name and the menu's Edition item tell the build and its edition. Each update adds three System.getTimer calls
// (two here, one in Dev.timed), a Face.displayMode and a histogram count; the minute's and
// the saves' work is Dev's (Dev, at its head), and the saves run inside the update that is due,
// outside its timed span. The face keeps updating under the menu and the measurement screens, so
// browsing them adds awake updates, and a setting changed there (the edition switch among them)
// counts a scene made. A callback the face gains later is inherited; one the collectors should
// hear of is overridden here.
class DevFace extends Face {

    // The face keeps its own flag, privately; this is the same one, for the timing.
    private var _asleep as Boolean = false;
    // The next update that draws makes the scene: the first, and the first after a change.
    private var _building as Boolean = true;

    function initialize() {
        Face.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var started = System.getTimer();
        Face.onUpdate(dc);
        var ms = System.getTimer() - started;
        // As the face tells its scenes apart (Face.onUpdate).
        var mode = Face.displayMode();
        var kind = DevPerf.AWAKE;
        if (mode == System.DISPLAY_MODE_OFF) {
            kind = DevPerf.OFF;
        } else if (_building) {
            kind = DevPerf.BUILD;
            _building = false;
        } else if (_asleep || (mode != null && mode != System.DISPLAY_MODE_HIGH_POWER)) {
            kind = DevPerf.LOW;
        }
        Dev.timed(kind, ms);
    }

    function settingsChanged() as Void {
        Face.settingsChanged();
        _building = true;
    }

    function onEnterSleep() as Void {
        _asleep = true;
        Face.onEnterSleep();
    }

    function onExitSleep() as Void {
        _asleep = false;
        Dev.woke();
        Face.onExitSleep();
    }

}
