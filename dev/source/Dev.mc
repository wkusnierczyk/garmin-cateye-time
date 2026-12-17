using Toybox.Application.Storage;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;

import Toybox.Lang;


// What the development build measures over a day of wear (#10; playbook,
// reference/performance.md): the time of each update by kind (DevPerf), how many of each, the
// wakes, the battery, the least free memory, since a reset the owner makes from the menu. Kept
// in storage across restarts, shown on the measurements screens (DevScreens) for the owner to
// photograph, and written to the device log as events and a summary every two hours: the app's
// own storage cannot be read back off the watch, and the log may be missing or rotated away
// (playbook, reference/testing.md).
//
// What it costs in always-on, where the face itself draws once a minute but updates every few
// seconds: each update, three System.getTimer calls, System.getDisplayMode and a histogram
// count (DevFace); once a minute (by System.getTimer, which allocates nothing) a
// System.getSystemStats for the battery; every SAVE_MINUTES five Storage.setValue calls, about
// 18 ms each on the watch (playbook, reference/storage.md), inside whichever update is running
// and in no histogram; every LOG_MINUTES a summary line. Nothing is drawn in always-on.
//
// Stored as one value per histogram (DevPerf.PART bytes) and the state, never a value of more
// than a few hundred bytes. Each save has a generation, stamped on every histogram's value and
// kept in the state, which is written last: load() takes the figures only when every value is of
// the state's generation, so a save cut short is never read as a mix of two, and each write only with MARGIN bytes free: an Out Of Memory inside
// Storage.setValue cannot be caught (playbook, reference/storage.md). A save without the room is
// skipped, counted (SKIPPED, on screen 3) and logged, and the next one writes everything.
module Dev {

    // The device log's prefix, so that its lines are found among others'.
    const LOG = "CTD ";
    // A histogram's key is this and its number, DevPerf.AWAKE to DevPerf.BUILD.
    const PERF_KEY = "devPerf";
    const STATE_KEY = "devState";

    // The figures besides the histograms, in this order in STATE_KEY's array.
    enum {
        SINCE,          // the reset, in epoch seconds
        BATTERY_START,  // the battery at the reset, in tenths of a percent
        BATTERY_LOW,    // the lowest battery since, in tenths
        BATTERY_NOW,    // the battery at the last reading, in tenths
        WAKES,          // the times the face woke (onExitSleep)
        CHANGES,        // the settings changed, on the watch or the phone
        STARTS,         // the app's starts
        FREE_LEAST,     // the least free memory after an update that drew, in bytes; -1 for none yet
        MEMORY,         // the memory the app has, in bytes
        CHARGED,        // 1 once the battery was charged since the reset, else 0
        SKIPPED,        // the saves skipped for want of free memory
        GENERATION,     // the last save's, stamped on each histogram's stored value
        STATE
    }

    // Every update counts; these are on the timer, in minutes.
    enum { SAVE_MINUTES = 10, LOG_MINUTES = 120 }
    // The free memory each write needs, in bytes: Heartrate Time's, which skips below it.
    enum { MARGIN = 8192 }
    // How far above the lowest reading since the reset the battery must be to have been charged,
    // in tenths of a percent: well above a reading's bounce of a percent or two, and less than any
    // charge worth the name. Or the watch says it is charging (System.Stats.charging), which a
    // face seldom sees, since a cable stops it.
    enum { CHARGE = 50 }

    var perf as ByteArray = DevPerf.empty();
    var state as Array<Number> = [0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0] as Array<Number>;
    // System.getTimer at the last minute's work, the last save and the last summary.
    var _minute as Number = 0;
    var _saved as Number = 0;
    var _logged as Number = 0;

    // The figures as stored, or a new day if there are none or they are not this version's.
    function start() as Void {
        var now = System.getTimer();
        _minute = now;
        _saved = now;
        _logged = now;
        if (!load()) {
            reset();
        }
        state[STARTS] += 1;
        log("start " + editionName() + " " + System.getSystemStats().battery.format("%.1f") + "%");
    }

    function stop() as Void {
        summary();
        log("stop");
        save();
    }

    // A new day of measurement: every figure from now on.
    function reset() as Void {
        var battery = batteryTenths();
        perf = DevPerf.empty();
        // The generations go on counting across a reset, so that no value of the day before can
        // pass for one of the new day's.
        var generation = state[GENERATION];
        state = fresh(Time.now().value(), battery);
        state[GENERATION] = generation;
        state[MEMORY] = System.getSystemStats().totalMemory;
        _logged = System.getTimer();
        log("reset " + editionName());
        save();
    }

    function fresh(since as Number, battery as Number) as Array<Number> {
        return [since, battery, battery, battery, 0, 0, 0, -1, 0, 0, 0, 0] as Array<Number>;
    }

    // An update of `kind` (DevPerf) that took `ms`.
    function timed(kind as Number, ms as Number) as Void {
        DevPerf.add(perf, kind, ms);
        if (kind == DevPerf.AWAKE || kind == DevPerf.BUILD) {
            var free = System.getSystemStats().freeMemory;
            if (state[FREE_LEAST] < 0 || free < state[FREE_LEAST]) {
                state[FREE_LEAST] = free;
            }
        }
        var now = System.getTimer();
        if (now - _minute >= 60000) {
            _minute = now;
            minute(now);
        }
    }

    function woke() as Void {
        state[WAKES] += 1;
    }

    function changed() as Void {
        state[CHANGES] += 1;
        log("settings " + editionName());
    }

    // Once a minute: the battery, and the save and the summary when they are due.
    function minute(now as Number) as Void {
        var stats = System.getSystemStats();
        reading((stats.battery * 10).toNumber(), stats.charging);
        if (now - _logged >= LOG_MINUTES * 60000) {
            _logged = now;
            summary();
        }
        if (now - _saved >= SAVE_MINUTES * 60000) {
            save();
        }
    }

    // Every histogram, then the state, each only with MARGIN bytes free.
    function save() as Void {
        store(DevPerf.HISTS + 1);
    }

    // The first `count` values of a save, of a new generation: the histograms, then the state.
    // Less than all of them is a save cut short (the tests make one).
    function store(count as Number) as Void {
        _saved = System.getTimer();
        state[GENERATION] += 1;
        for (var h = 0; h < count && h <= DevPerf.HISTS; h++) {
            var free = System.getSystemStats().freeMemory;
            if (free < MARGIN) {
                state[SKIPPED] += 1;
                log("save skipped free=" + free);
                return;
            }
            try {
                if (h < DevPerf.HISTS) {
                    Storage.setValue(PERF_KEY + h, DevPerf.part(perf, h, state[GENERATION]));
                } else {
                    Storage.setValue(STATE_KEY, state as Array<Storage.ValueType>);
                }
            } catch (e) {
                log("save failed");
                return;
            }
        }
    }

    // The figures as save() stored them; false, and nothing changed, when any is missing, is not
    // this version's, or is not of the stored state's generation.
    function load() as Boolean {
        try {
            var stored = Storage.getValue(STATE_KEY);
            if (!(stored instanceof Array) || stored.size() != STATE) {
                return false;
            }
            var parts = [] as Array<ByteArray>;
            for (var h = 0; h < DevPerf.HISTS; h++) {
                var part = Storage.getValue(PERF_KEY + h);
                if (!(part instanceof ByteArray)) {
                    return false;
                }
                parts.add(part);
            }
            var joined = DevPerf.join(parts, (stored as Array<Number>)[GENERATION]);
            if (joined == null) {
                return false;
            }
            perf = joined;
            state = stored as Array<Number>;
            return true;
        } catch (e) {
            return false;
        }
    }

    // The hours since the reset, in tenths.
    function tenthsOfHours() as Number {
        var seconds = Time.now().value() - state[SINCE];
        return seconds > 0 ? seconds / 360 : 0;
    }

    // A reading of the battery, in tenths of a percent. A charge is remembered until the next
    // reset, so that a battery back below where it was charged still reads as charged: its drop
    // since the reset is then no discharge rate. Kept in the state, which is stored with the rest.
    function reading(battery as Number, charging as Boolean) as Void {
        state[BATTERY_NOW] = battery;
        if (battery < state[BATTERY_LOW]) {
            state[BATTERY_LOW] = battery;
        }
        if (state[CHARGED] == 0 && (charging || battery >= state[BATTERY_LOW] + CHARGE)) {
            state[CHARGED] = 1;
            log("charged " + percent(state[BATTERY_LOW]) + ">" + percent(battery));
        }
    }

    // Whether the battery was charged since the reset.
    function charged() as Boolean {
        return state[CHARGED] == 1;
    }

    // One histogram as the log and the screens show it: n/p50/p95/max/mean, in milliseconds.
    function brief(kind as Number) as String {
        var f = DevPerf.figures(perf, kind);
        return f[DevPerf.N] + "/" + f[DevPerf.P50] + "/" + f[DevPerf.P95] + "/" + f[DevPerf.TOP] + "/"
            + f[DevPerf.MEAN];
    }

    // The summary line: the hours, each kind's n/p50/p95/max/mean, the wakes, the battery at the
    // reset and now (and c when it was charged since), the least free memory.
    function summary() as Void {
        var tenths = tenthsOfHours();
        log("P h=" + (tenths / 10) + "." + (tenths % 10)
            + " aw=" + brief(DevPerf.AWAKE) + " lo=" + brief(DevPerf.LOW)
            + " off=" + brief(DevPerf.OFF) + " bld=" + brief(DevPerf.BUILD)
            + " wk=" + state[WAKES] + " bat=" + percent(state[BATTERY_START]) + ">"
            + percent(state[BATTERY_NOW]) + (charged() ? "c" : "")
            + " free=" + state[FREE_LEAST]);
    }

    function log(text as String) as Void {
        var t = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        System.println(LOG + (t.month as Number).format("%02d") + "-" + t.day.format("%02d") + " "
            + t.hour.format("%02d") + ":" + t.min.format("%02d") + " " + text);
    }

    function editionName() as String {
        return Edition.isPremium() ? "Premium" : "Lite";
    }

    function batteryTenths() as Number {
        return (System.getSystemStats().battery * 10).toNumber();
    }

    function percent(tenths as Number) as String {
        return (tenths / 10) + "." + (tenths % 10);
    }

}
