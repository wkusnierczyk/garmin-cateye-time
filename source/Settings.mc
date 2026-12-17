import Toybox.Lang;


// What the face is drawn by, read from the stored settings (Options).
class Settings {

    // Options.colours() names them.
    static const PALETTE = [
        0xE9DCCB, 0xFE0101, 0xFF8F5F, 0xF5B42E, 0xF47FA0, 0xF4B6C2, 0x7FD6C2, 0x9FD3E6
    ] as Array<Number>;

    // Each in the order of its setting's values.
    private static const TRAILS = [15, 30, 45, 60] as Array<Number>;
    private static const LAPS = [Blink.HALF, Blink.SHUT, Blink.OPEN] as Array<Blink.Lid>;
    private static const CASUALS = [0, 3, 6, 10, 20, 30] as Array<Number>;

    // The trail's length in seconds.
    var trail as Number;
    // Whether the hour and minute paws are on a ring of their own, inside the trail.
    var ring as Boolean;
    var hourColour as Number;
    var minuteColour as Number;
    var trailColour as Number;
    var leaderColour as Number;
    var iris as Eyes.Iris;
    var openness as Eyes.Openness;
    var pupil as Eyes.Pupil;
    // How far the blink of a new minute or hour goes; OPEN is no blink.
    var lapBlink as Blink.Lid;
    // The seconds between casual blinks, 0 for none.
    var casualBlink as Number;
    var ticks as Boolean;
    var nose as Boolean;

    // chosen: the index of each setting's value, in the order of Options.all().
    function initialize(chosen as Array<Number>) {
        trail = TRAILS[chosen[0]];
        ring = chosen[1] == 1;
        hourColour = PALETTE[chosen[2]];
        minuteColour = PALETTE[chosen[3]];
        trailColour = PALETTE[chosen[4]];
        // The first value is the trail's own colour, whatever that is.
        leaderColour = chosen[5] == 0 ? trailColour : PALETTE[chosen[5] - 1];
        iris = chosen[6] as Eyes.Iris;
        openness = chosen[7] as Eyes.Openness;
        pupil = chosen[8] as Eyes.Pupil;
        lapBlink = LAPS[chosen[9]];
        casualBlink = CASUALS[chosen[10]];
        ticks = chosen[11] == 1;
        nose = chosen[12] == 1;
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
