import Toybox.Lang;


// What the face is drawn by (design/DESIGN.md §11).
class Settings {

    // The trail's length in seconds.
    var trail as Number = 60;
    // Whether the hour and minute paws are on a ring of their own, inside the trail.
    var ring as Boolean = false;
    var hourColour as Number = 0xFE0101;
    var minuteColour as Number = 0xFF8F5F;
    var trailColour as Number = 0xE9DCCB;
    var leaderColour as Number = 0xE9DCCB;
    var iris as Eyes.Iris = Eyes.GREEN;
    var openness as Eyes.Openness = Eyes.WIDE_OPEN;
    var pupil as Eyes.Pupil = Eyes.MEDIUM;
    // How far the blink of a new minute or hour goes; OPEN is no blink.
    var lapBlink as Blink.Lid = Blink.HALF;
    // The seconds between casual blinks, 0 for none.
    var casualBlink as Number = 10;
    var ticks as Boolean = true;
    var nose as Boolean = true;

    function initialize() {
    }

}
