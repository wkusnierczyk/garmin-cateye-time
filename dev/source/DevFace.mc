using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

import Toybox.Lang;


// The development build's face: the face itself, every update timed (Dev, DevPerf), and while
// awake the build and the edition it runs as, small, under the nose: so that the owner sees the
// development build is the one running and that the switch took. The always-on scene is the
// face's own, untouched: nothing is drawn there, and the timing adds two timer reads and a
// histogram count. A callback the face gains later is inherited; one the collectors should hear
// of is overridden here.
class DevFace extends Face {

    // How far down the label's top is, as a fraction of the screen's side: below the nose
    // (Layout.NOSE_Y), well inside the trail.
    private const LABEL_Y = 0.66;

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
        var mode = System.getDisplayMode();
        var kind = DevPerf.AWAKE;
        if (mode == System.DISPLAY_MODE_OFF) {
            kind = DevPerf.OFF;
        } else if (_building) {
            kind = DevPerf.BUILD;
            _building = false;
        } else if (_asleep || mode != System.DISPLAY_MODE_HIGH_POWER) {
            kind = DevPerf.LOW;
        }
        Dev.timed(kind, ms);
        if (!_asleep && mode == System.DISPLAY_MODE_HIGH_POWER) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(dc.getWidth() / 2, (dc.getHeight() * LABEL_Y).toNumber(), Graphics.FONT_XTINY,
                "DEV " + Dev.editionName().toUpper(), Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    function settingsChanged() as Void {
        Face.settingsChanged();
        _building = true;
    }

    function onHide() as Void {
        Face.onHide();
        Dev.save();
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
