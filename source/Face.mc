using Toybox.Graphics;
using Toybox.Math;
using Toybox.System;
using Toybox.WatchUi;

import Toybox.Lang;


// The watch face's view. Named after its role rather than View: a class extending an app's own
// View overflows the stack in its initialiser (wkusnierczyk/garmin-heartrate-time#33).
//
// The whole scene is drawn at every update, since every print on the trail fades a little each
// second. What does not change from one second to the next is in a Scene, prepared once. With
// the seconds paws off the trail is not drawn, but an awake update still comes every second, as
// the system sends it, and the eyes still need it: a blink lasts a second (§6).
//
// In low power, once a minute, a screen that can burn in (AMOLED) shows the always-on scene; one
// that cannot (MIP) shows the awake face, the eyes open and the trail as it stands (§10, issue #61).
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
    // Set on waking (onExitSleep) until the first awake update, which draws the wake blink (§6.3).
    // Kept through updates that draw nothing or the always-on scene meanwhile: low power can still
    // be drawn after onExitSleep (Now.alwaysOn).
    private var _woke as Boolean = false;
    // The watch's 12 or 24 hours, read once a minute (§4).
    private var _is24 as Boolean = true;
    private var _is24ReadAt as Number = -1;
    // The date's text, written once a minute (§4.5), and the minute it was written in, counted from
    // the epoch as Now.seconds counts seconds.
    private var _date as String = "";
    private var _dateReadAt as Number = -1;
    // The date the tests give in place of today's (setToday), or null.
    private var _today as [Number, Number, Number]? = null;
    // The date the last update drew, null if it drew none; for the tests.
    private var _drawnDate as String? = null;
    // The awake time the last update drew, null if it drew none; for the tests.
    private var _drawnTime as String? = null;
    // Whether the screen needs protecting from burn-in, AMOLED's does and MIP's does not: whether
    // low power draws the always-on scene or the awake face. Read once, as the screen never changes.
    private var _burnIn as Boolean;
    // The lids the last update drew the eyes with, null if it drew no awake face; for the tests.
    private var _lids as [Blink.Lid, Blink.Lid]? = null;
    // Adaptive's sunrise and sunset (§5.5), kept through changes of the settings.
    private var _daylight as Daylight = new Daylight();
    // The minute Adaptive's or Changing's hue was last worked out in, counted from the epoch as
    // _dateReadAt is; -1 for a scene that has none yet.
    private var _hueAt as Number = -1;

    function initialize() {
        WatchFace.initialize();
        Math.srand(System.getTimer());
        _burnIn = System.getDeviceSettings().requiresBurnInProtection;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        draw(dc, displayMode(), null, null);
    }

    // An update, in the display's mode, at the clock's moment and in the second `now` the casual
    // blink counts in, or those of the moment (Now) where they are null: the tests give them, to
    // draw a chosen second through the face.
    function draw(
        dc as Graphics.Dc, mode as System.DisplayMode?, clock as System.ClockTime?, now as Number?
    ) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        _lids = null;
        _drawnDate = null;
        _drawnTime = null;
        // Updates come while the display is off too, and what they draw is shown
        // (wkusnierczyk/garmin-matrix-time#212): the watch's sleep mode is to stay dark.
        if (mode == System.DISPLAY_MODE_OFF) {
            return;
        }
        // Through Now, which the capture build answers from a frozen moment (#17).
        if (clock == null) {
            clock = Now.clockTime();
        }
        if (now == null) {
            now = Now.seconds();
        }
        var scene = _scene;
        if (scene == null) {
            // The hue first, so that the eyes load the irises of the moment, once.
            var settings = Settings.read();
            _hueAt = -1;
            follow(settings, clock, now);
            scene = new Scene(settings, dc);
            _scene = scene;
        } else {
            // The awake irises load again at the next awake update (drawWoken), not while always-on
            // shows: always-on draws no iris.
            follow(scene.settings, clock, now);
        }
        var lowPower = Now.alwaysOn(_asleep, mode);
        if (lowPower && _burnIn) {
            drawAlwaysOn(dc, scene, clock);
        } else {
            drawWoken(dc, scene, clock, now, lowPower);
        }
    }

    // Adaptive's or Changing's hue (§5.5), worked out once a minute, in the second `now`: by the time
    // of day and the day's sunrise and sunset (Daylight), or by the day of the week. Whether it
    // changed. The awake eyes load their irises again at their next draw (Eyes.follow); always-on
    // reads it at its update.
    private function follow(settings as Settings, clock as System.ClockTime, now as Number) as Boolean {
        if (!settings.colour.follows()) {
            return false;
        }
        var minute = now / 60;
        if (minute == _hueAt) {
            return false;
        }
        _hueAt = minute;
        var hue = settings.iris == Eyes.CHANGING
            ? Hues.weekday(today()[0])
            : _daylight.hueAt(clock, now);
        return settings.setHue(hue);
    }

    // Today as Now.today has it, or the tests' date (setToday).
    private function today() as [Number, Number, Number] {
        var today = _today;
        return today != null ? today : Now.today();
    }

    // For the tests: Adaptive's sunrise and daylight in minutes, the position never read (left out of
    // a release build).
    (:debug)
    function pinDaylight(sunrise as Number, daylight as Number) as Void {
        _daylight.pin(sunrise, daylight);
    }

    // The display's mode, or null where the watch cannot tell it. Not every watch has
    // System.getDisplayMode, whatever its API level: the fenix 7X (Connect IQ 5.2) has none, and
    // asking crashes the face (issue #22). Without it, the sleep callbacks alone tell the scenes
    // apart.
    static function displayMode() as System.DisplayMode? {
        return (System has :getDisplayMode) ? System.getDisplayMode() : null;
    }

    // The scene the last update drew, for the tests (left out of a release build).
    (:debug)
    function lastScene() as Scene? {
        return _scene;
    }

    // The lids the last update drew the eyes with, null if it drew always-on or nothing, for the
    // tests (left out of a release build).
    (:debug)
    function lastLids() as [Blink.Lid, Blink.Lid]? {
        return _lids;
    }

    // The date the last update drew, null if it drew none, for the tests (left out of a release
    // build).
    (:debug)
    function lastDate() as String? {
        return _drawnDate;
    }

    // The awake time the last update drew under the nose, null if it drew none (always-on's is
    // not this), for the tests (left out of a release build).
    (:debug)
    function lastTime() as String? {
        return _drawnTime;
    }

    // For the tests: a date in place of today's (Now.today), as it takes them; null for today's
    // again (left out of a release build).
    (:debug)
    function setToday(today as [Number, Number, Number]?) as Void {
        _today = today;
    }

    // For the tests, which run on one screen: whether it needs protecting from burn-in (left out of
    // a release build).
    (:debug)
    function setBurnIn(burnIn as Boolean) as Void {
        _burnIn = burnIn;
    }

    // The settings are read again, and the scene made, at the next update.
    function settingsChanged() as Void {
        _scene = null;
    }

    function onEnterSleep() as Void {
        _asleep = true;
        _woke = false;
        WatchUi.requestUpdate();
    }

    // The wrist raised: on MIP too, where low power drew the awake face, resting (§10).
    function onExitSleep() as Void {
        _asleep = false;
        _woke = true;
        WatchUi.requestUpdate();
    }

    // The eyes and the time trailing them, H:MM on 12 or 24 hours as awake, behind the
    // checkerboard (§10).
    private function drawAlwaysOn(dc as Graphics.Dc, scene as Scene, clock as System.ClockTime) as Void {
        scene.alwaysOn(dc).draw(dc, Clock.shownHour(clock.hour, is24(clock.min)), clock.min);
    }

    // The watch's own 12 or 24 hours, read once a minute rather than every second
    // (getDeviceSettings builds a whole object), so a change there shows within a minute.
    private function is24(minute as Number) as Boolean {
        if (minute != _is24ReadAt) {
            _is24 = System.getDeviceSettings().is24Hour;
            _is24ReadAt = minute;
        }
        return _is24;
    }

    // H:MM, centred on its point (§4); none with the Time setting off, whose scene has no digits.
    private function drawTime(dc as Graphics.Dc, scene as Scene, clock as System.ClockTime) as Void {
        var font = scene.digits;
        if (font == null) {
            return;
        }
        var text = Clock.text(clock.hour, clock.min, is24(clock.min));
        dc.setColor(scene.settings.timeColour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(scene.time[0], scene.time[1], font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        _drawnTime = text;
    }

    // The date, above the eyes, in the time's colour (§4.5), in the second `now` (Now.seconds).
    // Written once a minute: Gregorian.info makes an object, and the date changes only at midnight,
    // which starts a minute. The minute is counted from the epoch, not read off the clock, so that
    // the same time of day a day later is a minute of its own too. MIP's low power, drawn once a
    // minute, writes it at every update.
    private function drawDate(dc as Graphics.Dc, scene as Scene, now as Number) as Void {
        var font = scene.dateFont;
        if (font == null) {
            return;
        }
        var minute = now / 60;
        if (minute != _dateReadAt) {
            var day = today();
            _date = Clock.date(day[0], day[1], day[2]);
            _dateReadAt = minute;
        }
        dc.setColor(scene.settings.timeColour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(scene.date[0], scene.date[1], font, _date,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        _drawnDate = _date;
    }

    // The awake face; resting, in low power on a screen with no always-on scene, with the eyes open
    // and no casual blink counted: the next one is drawn anew on waking (CasualBlink.blinks). The
    // first awake update after a wrist raise draws the wake blink, unless the casual blink is off.
    private function drawWoken(
        dc as Graphics.Dc, scene as Scene, clock as System.ClockTime, now as Number, resting as Boolean
    ) as Void {
        // Adaptive's or Changing's hue, if it changed since the eyes were last drawn: a compare and
        // nothing more otherwise.
        scene.eyes.follow();
        var settings = scene.settings;

        var blinking = false;
        if (!resting) {
            blinking = _casual.blinks(now, settings.casualBlink, (Math.rand() % 1000) / 1000.0, _woke);
            _woke = false;
        }
        var lids = Blink.at(clock.min, clock.sec, settings.lapBlink, blinking, resting);
        _lids = lids;
        // First, since the lids blacken their cells' corners.
        scene.eyes.draw(dc, lids);

        if (settings.nose) {
            dc.setColor(NOSE_COLOUR, Graphics.COLOR_TRANSPARENT);
            scene.nose.draw(dc, 0, "A");
        }
        drawTime(dc, scene, clock);
        drawDate(dc, scene, now);
        // At the rim, under the trail (§3.1).
        if (settings.ticks) {
            dc.setColor(TICK_COLOUR, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 12; i++) {
                scene.ticks.draw(dc, i, TICK_GLYPHS[i]);
            }
        }

        // Back to front: the oldest print first, the newest last (§3.2). None with the seconds
        // paws off (§11): the scene has no prints then.
        var prints = scene.prints;
        if (prints != null) {
            var shades = scene.shades;
            var slots = scene.slots;
            for (var age = shades.size() - 1; age >= 0; age--) {
                var slot = Trail.slotOf(clock.sec, age);
                dc.setColor(shades[age], Graphics.COLOR_TRANSPARENT);
                prints.draw(dc, slot, slots[slot]);
            }
        }
    }

}
