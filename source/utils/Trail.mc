import Toybox.Lang;


// The arithmetic of the walk: which slot each print is in, and how far it has faded
// (design/DESIGN.md §3, §4.1).
module Trail {

    const SLOTS = 60;

    // The slot of the print left `age` seconds ago.
    function slotOf(second as Number, age as Number) as Number {
        return (second - age + SLOTS) % SLOTS;
    }

    // The hour paw moves like an analog hour hand, a slot every 12 minutes.
    function hourSlot(hour as Number, minute as Number) as Number {
        return (hour % 12) * 5 + minute / 12;
    }

    // How much is left of a print `age` seconds old on a trail of `length`: all of the newest,
    // nothing of the oldest.
    function opacity(age as Number, length as Number) as Float {
        var left = 1.0 - age.toFloat() / (length - 1);
        return left > 0.0 ? left : 0.0;
    }

    // A colour at an opacity over black. Each channel on its own, so that none borrows from
    // its neighbour.
    function faded(colour as Number, opacity as Float) as Number {
        var red = (((colour >> 16) & 0xFF) * opacity + 0.5).toNumber();
        var green = (((colour >> 8) & 0xFF) * opacity + 0.5).toNumber();
        var blue = ((colour & 0xFF) * opacity + 0.5).toNumber();
        return (red << 16) | (green << 8) | blue;
    }

    // The trail's colours by age, the newest print's first. The oldest print, which has faded
    // to nothing, has none: it is not drawn.
    function shades(colour as Number, leader as Number, length as Number) as Array<Number> {
        var all = new [length - 1] as Array<Number>;
        all[0] = leader;
        for (var age = 1; age < length - 1; age++) {
            all[age] = faded(colour, opacity(age, length));
        }
        return all;
    }

}
