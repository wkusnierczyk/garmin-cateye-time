using Toybox.System;

import Toybox.Lang;


// The capture build's clock and display mode (#17): source/Now.mc's functions, answered from the
// moment in Frame.mc rather than from the watch. Compiled only through graphics.jungle, which also
// excludes source/Now.mc's (:live) definitions, and never shipped.
//
// Only the triggers are fixed. What is drawn comes from the face's own code, in the real
// simulator, reading these exactly as it reads the watch: a frozen frame is the one the watch
// shows at that moment, as the face draws once a second, at a whole second.
module Now {

    // The moment's hour, minute and second, on the simulator's own ClockTime.
    function clockTime() as System.ClockTime {
        var ct = System.getClockTime();
        var t = Frame.MOMENT;
        ct.hour = (t / 3600) % 24;
        ct.min = (t / 60) % 60;
        ct.sec = t % 60;
        return ct;
    }

    // The same second at every update: the casual blink's first one is always at least a second
    // ahead (Blink.first), so it never comes, and every frame has the eyes open. This also relies on
    // the simulator never calling onExitSleep in the capture build: a wake blink drawn at a second
    // that never advances would hold, and every frame would have the eyes half shut.
    function seconds() as Number {
        return Frame.MOMENT;
    }

    // Always-on is the simulator's Display Mode, which cannot be set without its window: forced
    // here instead. The always-on scene reads nothing else of the display mode.
    function alwaysOn(asleep as Boolean, mode as System.DisplayMode?) as Boolean {
        return Frame.ALWAYS_ON;
    }

}
