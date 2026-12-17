using Toybox.Graphics;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;

import Toybox.Lang;


// The measurements (Dev), on screens of plain text for the owner to photograph (playbook,
// reference/testing.md: every figure on a screen too, never only in the log). Opened from the
// menu's Measurements row; up and down, or a swipe, step through the screens, select steps to the
// next, back returns to the menu. The figures are read again each time a screen is drawn.
//
// Each kind of update (DevPerf) is its count and its count an hour, then in milliseconds the
// median and the 95th percentile (each its bucket's top, up to a quarter high: DevPerf), the
// largest and the mean. The labels are short, AOD for always-on and Off for the display off: the
// 320 px Venu Sq 2 has room for some 22 characters of the smallest font. dev/source/tests/
// DevScreensTest.mc holds every line inside the screen, round or rectangular.
class DevScreens extends WatchUi.View {

    enum { UPDATES, MORE, WAKES, BATTERY, COUNT }

    private var _screen as Number = UPDATES;

    function initialize() {
        View.initialize();
    }

    function turn(by as Number) as Void {
        _screen = (_screen + by + COUNT) % COUNT;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var lines = DevScreens.lines(_screen);
        var font = Graphics.FONT_XTINY;
        var height = dc.getFontHeight(font);
        var y = (dc.getHeight() - lines.size() * height) / 2;
        for (var i = 0; i < lines.size(); i++) {
            // The header in grey, the figures in white.
            dc.setColor(i == 0 ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(dc.getWidth() / 2, y + i * height, font, lines[i], Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // A screen's lines, the first its header.
    static function lines(screen as Number) as Array<String> {
        var tenths = Dev.tenthsOfHours();
        var hours = (tenths / 10) + "." + (tenths % 10) + " h";
        var header = (screen + 1) + "/" + COUNT + " " + Dev.editionName() + " · " + hours;
        var state = Dev.state;
        if (screen == UPDATES) {
            return [header, "Awake " + rate(DevPerf.AWAKE, tenths)]
                .addAll(times(DevPerf.AWAKE))
                .add("AOD " + rate(DevPerf.LOW, tenths))
                .addAll(times(DevPerf.LOW)) as Array<String>;
        }
        if (screen == MORE) {
            return [header, "Off " + rate(DevPerf.OFF, tenths)]
                .addAll(times(DevPerf.OFF))
                .add("Scene made " + DevPerf.figures(Dev.perf, DevPerf.BUILD)[DevPerf.N])
                .addAll(times(DevPerf.BUILD)) as Array<String>;
        }
        if (screen == WAKES) {
            return [
                header,
                "Wakes " + perHour(state[Dev.WAKES], tenths),
                "Settings changed " + state[Dev.CHANGES],
                "Starts " + state[Dev.STARTS],
                "Saves skipped " + state[Dev.SKIPPED]
            ] as Array<String>;
        }
        var stats = System.getSystemStats();
        var t = Gregorian.info(new Time.Moment(state[Dev.SINCE]), Time.FORMAT_SHORT);
        var drop = "charged since";
        if (!Dev.charged() && tenths > 0) {
            drop = ((state[Dev.BATTERY_START] - state[Dev.BATTERY_NOW]) / tenths.toFloat()).format("%.2f") + " %/h";
        }
        var free = state[Dev.FREE_LEAST];
        return [
            header,
            "Since " + (t.month as Number).format("%02d") + "-" + t.day.format("%02d") + " "
                + t.hour.format("%02d") + ":" + t.min.format("%02d"),
            "Battery " + Dev.percent(state[Dev.BATTERY_START]) + " > " + Dev.percent(state[Dev.BATTERY_NOW]) + " %",
            "Drop " + drop,
            "Watch says " + stats.batteryInDays.format("%.1f") + " days",
            "Least free " + (free < 0 ? "-" : (free / 1024) + " KB"),
            "of " + (state[Dev.MEMORY] / 1024) + " KB"
        ] as Array<String>;
    }

    // n and n an hour.
    static function rate(kind as Number, tenths as Number) as String {
        return perHour(DevPerf.figures(Dev.perf, kind)[DevPerf.N], tenths);
    }

    static function perHour(n as Number, tenths as Number) as String {
        return n + (tenths > 0 ? " · " + (n * 10 / tenths) + "/h" : "");
    }

    // A kind's times, two lines.
    static function times(kind as Number) as Array<String> {
        var f = DevPerf.figures(Dev.perf, kind);
        return [
            "p50 " + f[DevPerf.P50] + " · p95 " + f[DevPerf.P95] + " ms",
            "max " + f[DevPerf.TOP] + " · mean " + f[DevPerf.MEAN] + " ms"
        ] as Array<String>;
    }

}


class DevScreensDelegate extends WatchUi.BehaviorDelegate {

    private var _view as DevScreens;

    function initialize(view as DevScreens) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.turn(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.turn(-1);
        return true;
    }

    function onSelect() as Boolean {
        _view.turn(1);
        return true;
    }

}
