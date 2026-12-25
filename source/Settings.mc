using Toybox.WatchUi;

import Toybox.Lang;


// What the face is drawn by, read from the stored settings (Options).
class Settings {

    // Options.colours() names them.
    static const PALETTE = [
        0xE9DCCB, 0xFE0101, 0xFF8F5F, 0xF5B42E, 0xF47FA0, 0xF4B6C2, 0x7FD6C2, 0x9FD3E6
    ] as Array<Number>;

    // The time's light grey (§4.3), with Time colour Light grey; with Eyes, EyeColour's.
    static const TIME_GREY = 0x9A8F84;

    // Each in the order of its setting's values.
    private static const TRAILS = [15, 30, 45, 60] as Array<Number>;
    private static const LAPS = [Blink.HALF, Blink.SHUT, Blink.OPEN] as Array<Blink.Lid>;
    private static const CASUALS = [0, 3, 6, 10, 20, 30] as Array<Number>;

    // Whether the seconds are drawn, as the trail of prints: the setting, on a screen that has
    // them (pawsOnScreen). Off, the trail's own settings (its length and colours) are kept but do
    // nothing.
    var paws as Boolean;
    // The trail's length in seconds.
    var trail as Number;
    // Whether the time is in the eyes' colour (§4.3, EyeColour.timeColour) rather than a grey
    // (Light grey): the awake face's TIME_GREY, or always-on's own (timeColourOr).
    var timeInEyesColour as Boolean;
    // The colour of the awake time's digits and the date: the eyes', or the light grey. Adaptive's
    // and Changing's changes with their hue (setHue).
    var timeColour as Number;
    // Whether the time is drawn under the nose, awake (§4); always-on draws it whatever this says
    // (§10).
    var time as Boolean;
    var trailColour as Number;
    var leaderColour as Number;
    var iris as Eyes.Iris;
    // Intensity Saturated (§5.5), on a screen that has it: never on MIP (flatIrises), where the
    // setting is kept but does nothing.
    var saturated as Boolean;
    // What the eye colour and the intensity make of the eyes, the time's colour and always-on's.
    var colour as EyeColour;
    var openness as Eyes.Openness;
    var pupil as Eyes.Pupil;
    // How far the blink of a new minute or hour goes; OPEN is no blink.
    var lapBlink as Blink.Lid;
    // The seconds between casual blinks, 0 for none.
    var casualBlink as Number;
    var ticks as Boolean;
    var nose as Boolean;
    // Whether the date is drawn above the eyes, awake (§4.5).
    var date as Boolean;

    // chosen: the index of each setting's value, in the order of Options.all().
    function initialize(chosen as Array<Number>) {
        paws = chosen[0] == 1 && pawsOnScreen();
        trail = TRAILS[chosen[1]];
        time = chosen[3] == 1;
        trailColour = PALETTE[chosen[4]];
        // The first value is the trail's own colour, whatever that is.
        leaderColour = chosen[5] == 0 ? trailColour : PALETTE[chosen[5] - 1];
        iris = chosen[6] as Eyes.Iris;
        var flat = flatIrises();
        saturated = chosen[7] == 1 && !flat;
        colour = new EyeColour(iris, saturated, flat);
        // The first value is the eyes' colour, whichever iris is chosen.
        timeInEyesColour = chosen[2] == 0;
        timeColour = timeColourOr(TIME_GREY);
        openness = chosen[8] as Eyes.Openness;
        pupil = chosen[9] as Eyes.Pupil;
        lapBlink = LAPS[chosen[10]];
        casualBlink = CASUALS[chosen[11]];
        ticks = chosen[12] == 1;
        nose = chosen[13] == 1;
        date = chosen[14] == 1;
    }

    // The time's colour as the Time colour setting has it: the eyes', or else the grey given, which
    // the awake face and always-on each have their own of.
    function timeColourOr(grey as Number) as Number {
        return timeInEyesColour ? colour.timeColour() : grey;
    }

    // Adaptive's or Changing's hue of the moment (Face.follow), and the time's colour with it.
    // Whether it changed, so that the eyes load their irises again (Eyes.follow).
    function setHue(hue as Hues.Hue) as Boolean {
        if (hue == colour.hue) {
            return false;
        }
        colour.hue = hue;
        timeColour = timeColourOr(TIME_GREY);
        return true;
    }

    // Whether this screen's irises are flat colours, a MIP screen's of 64 (owner, 25 December 2026,
    // issue #71): no gradients, no fibres, no shadow, and no Intensity, which leaves the watch's menu
    // there (SettingsMenu.shown). A resource, FlatIrises, that the artwork of those screens sets true
    // (tools/make-artwork.py, FLAT_SIDE).
    static function flatIrises() as Boolean {
        return WatchUi.loadResource(Rez.JsonData.FlatIrises) as Boolean;
    }

    // Whether this screen draws the seconds paws at all: not on a face narrower than 280 px, where
    // the prints would be too small (the MIP watches at 218, 240 and 260 px; owner, 19 December
    // 2026, issue #61). There the paws are off whatever Seconds paws says, and the setting and the
    // trail's leave the watch's menu (SettingsMenu.shown). A resource, SecondsPaws, that the
    // artwork of those screens sets false (tools/make-artwork.py, PAWS_SIDE).
    static function pawsOnScreen() as Boolean {
        return WatchUi.loadResource(Rez.JsonData.SecondsPaws) as Boolean;
    }

    // The settings as they are stored now.
    static function read() as Settings {
        var options = Options.all();
        var chosen = new [options.size()] as Array<Number>;
        for (var i = 0; i < options.size(); i++) {
            chosen[i] = options[i].read();
        }
        return new Settings(chosen);
    }

}
