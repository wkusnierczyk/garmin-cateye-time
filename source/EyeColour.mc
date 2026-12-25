import Toybox.Lang;


// What the Eye colour and Intensity settings make of the eyes (design/DESIGN.md §5.5): which
// irises they have, the Time colour Eyes (§4.3) and the always-on eyes' fill (§10).
//
// Amber, Green and Blue are one hue each; Split, Blue on the left and Amber on the right; Adaptive
// and Changing one hue at a time, which the face works out once a minute and sets here (Face.follow,
// Settings.setHue); the rainbows have bitmaps of their own (Eyes), and yellow for the time. On a MIP
// screen every colour is its flat one and there is no Intensity (flat).
class EyeColour {

    var iris as Eyes.Iris;
    var saturated as Boolean;
    // Whether the screen is MIP's, whose irises are flat colours of its 64 (Settings.flatIrises).
    var flat as Boolean;
    // The hue that colours the time, and the irises of a one-hue colour: Split's right eye's, a
    // rainbow's yellow, or Adaptive's and Changing's of the moment (Green until the face sets it).
    var hue as Hues.Hue;

    function initialize(iris_ as Eyes.Iris, saturated_ as Boolean, flat_ as Boolean) {
        iris = iris_;
        flat = flat_;
        saturated = saturated_ && !flat_;
        hue = ([Hues.AMBER, Hues.GREEN, Hues.BLUE, Hues.YELLOW, Hues.YELLOW, Hues.AMBER, Hues.GREEN,
            Hues.GREEN] as Array<Hues.Hue>)[iris_];
    }

    // Whether the hue follows the time: Adaptive's the time of day, Changing's the day.
    function follows() as Boolean {
        return iris == Eyes.ADAPTIVE || iris == Eyes.CHANGING;
    }

    function isRainbow() as Boolean {
        return iris == Eyes.RED_RAINBOW || iris == Eyes.VIOLET_RAINBOW;
    }

    // The hue of each eye, left then right: Split's two, else the one hue (a rainbow's yellow, for
    // always-on's fill).
    function eyeHues() as [Hues.Hue, Hues.Hue] {
        return iris == Eyes.SPLIT ? [Hues.BLUE, Hues.AMBER] : [hue, hue];
    }

    // A hue's colour, the middle of its iris: at the intensity, or MIP's flat one.
    function colourOf(of as Hues.Hue) as Number {
        return (flat ? Hues.FLAT : saturated ? Hues.SATURATED : Hues.SOFT)[of];
    }

    // The time's colour with Time colour Eyes (§4.3).
    function timeColour() as Number {
        return colourOf(hue);
    }

}
