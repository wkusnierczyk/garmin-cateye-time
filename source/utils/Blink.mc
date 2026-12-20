import Toybox.Lang;


// When the eyes blink, and how far (design/DESIGN.md §6). The watch draws at most once a
// second, so a blink is whole seconds with the lids at one height.
module Blink {

    // How far the lids are down, in the order of the glyphs of the Lids fonts.
    enum Lid {
        OPEN = 0,
        HALF = 1,
        SHUT = 2
    }

    // How long the blink of a new minute or hour lasts, from :00.
    const LAP_SECONDS = 2;

    // The lids of the left and the right eye for the blink of a new minute, the right eye's
    // alone, or of a new hour, both eyes'. depth is how far that blink goes.
    function lap(minute as Number, second as Number, depth as Lid) as [Lid, Lid] {
        if (second >= LAP_SECONDS) {
            return [OPEN, OPEN];
        }
        return [minute == 0 ? depth : OPEN, depth];
    }

    // The seconds to the next casual blink: `every`, give or take 40 %, where `random` is 0 to
    // 1. At least 2, so that the eyes open between two blinks.
    function gap(every as Number, random as Float) as Number {
        var seconds = (every * (0.6 + 0.8 * random) + 0.5).toNumber();
        return seconds < 2 ? 2 : seconds;
    }

    // The seconds to the first casual blink once the face is drawn again: anywhere from the next
    // second to the whole interval, as if the cat had been blinking all along. With a whole gap
    // each time, a glance would end before the longer intervals ever blinked.
    function first(every as Number, random as Float) as Number {
        return 1 + (random * (every - 1) + 0.5).toNumber();
    }

    // The lids an update draws: the lap blink's, each eye at least half shut if a casual blink is
    // due (`blinking`). Open whatever the time if `resting`: the awake face in low power on a screen
    // with no always-on scene (MIP, design/DESIGN.md §10), whose update comes once a minute, at :00,
    // where the lap blink would hold an eye shut until the next one, as would a casual blink's second.
    function at(minute as Number, second as Number, depth as Lid, blinking as Boolean, resting as Boolean) as [Lid, Lid] {
        if (resting) {
            return [OPEN, OPEN];
        }
        var lids = lap(minute, second, depth);
        return blinking ? casual(lids) : lids;
    }

    // The lids during a casual blink: each eye at least half shut. Half, not shut: a fully shut
    // eye held for a whole second reads as a wink or a glitch, half as a sleepy cat (§6.3). An
    // eye already further down for a lap blink stays there.
    function casual(lids as [Lid, Lid]) as [Lid, Lid] {
        return [lids[0] > HALF ? lids[0] : HALF, lids[1] > HALF ? lids[1] : HALF];
    }

}


// The casual blinks: both eyes half shut for one second, at random intervals (Blink.casual), and
// one on waking, in the first second awake after a wrist raise, so that the eyes react to being
// looked at (the wake blink, design/DESIGN.md §6.3).
class CasualBlink {

    // The second the next blink is due, and that of the last one; null before the first.
    private var _next as Number? = null;
    private var _blinkAt as Number? = null;

    // Whether the eyes blink in the second `now`, a count of seconds; every is the interval
    // set, 0 for none, and random, 0 to 1, spreads the next gap. A second drawn twice gets one
    // answer. A blink that fell due while nothing was drawn is dropped, and the next is drawn anew
    // (Blink.first). woke, for the first second awake after a wrist raise, blinks then whether or
    // not a blink is due, unless every is 0: one blink, never two running, and the next a whole gap
    // after it, as after any casual blink.
    function blinks(now as Number, every as Number, random as Float, woke as Boolean) as Boolean {
        if (every == 0) {
            _next = null;
            _blinkAt = null;
            return false;
        }
        if (_blinkAt == now) {
            return true;
        }
        var next = _next;
        var due = woke || (next != null && now == next);
        if (due) {
            _blinkAt = now;
        }
        // A blink due further off than any gap is from another interval, or another time of day.
        if (due) {
            _next = now + Blink.gap(every, random);
        } else if (next == null || now > next || next - now > Blink.gap(every, 1.0)) {
            _next = now + Blink.first(every, random);
        }
        return due;
    }

}
