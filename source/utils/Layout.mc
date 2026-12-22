using Toybox.Math;

import Toybox.Lang;


// Where everything stands (design/DESIGN.md §3 to §5), as fractions of the face's side, so
// that one layout serves every resolution. The face is a circle: on a square screen its side is
// the screen's, on a rectangular one 96 % of the largest circle's that fits, centred (§2; frame). §15
// there has them beside the mockups' pixels. The shapes' own sizes are in tools/make-artwork.py,
// which draws them.
module Layout {

    // The seconds trail's radius, and how far a print stands out of it or inside it (§3.1).
    const TRACK = 0.43269;
    const GAIT = 0.01202;
    // The hour ticks' middle, and the longer one's at 12 o'clock: both end at the rim (§3.1).
    const TICKS = 0.48558;
    const TICK_TOP = 0.48197;

    // The eyes' centres: how far from the middle, and how far down (§5.2).
    const EYE_X = 0.21875;
    const EYE_Y = 0.46635;
    // How far down the nose is (§5.6).
    const NOSE_Y = 0.58654;
    // How far down the time's middle is, below the nose; it is centred across the face (§4).
    const TIME_Y = 0.72115;
    // How far down the date's middle is, above the eyes (the forehead); it is centred across the
    // face, like the time (§4.5): 112 px at 416, moved up from 118 for the larger date (issue #68).
    const DATE_Y = 0.26923;

    // On a rectangular screen, the face's side as a fraction of the largest circle's that fits,
    // so that the ticks at the rim clear the screen's sides (§2; the owner's pick, 18 December
    // 2026). tools/make-artwork.py draws the rectangles' artwork at the same side, from its own
    // RECTANGLE_SCALE, and refuses to run if the two differ.
    const RECTANGLE_SCALE = 0.96;

    // The face's square on a screen of width x height: its side, the narrower of the two, and
    // where it starts along x and along y, so that it is centred. The rest is the corners, black.
    // On a rectangular screen the side is RECTANGLE_SCALE of the narrower, rounded to an even
    // number of pixels so that the square is centred on whole pixels.
    function frame(width as Number, height as Number) as [Number, Number, Number] {
        var side = width < height ? width : height;
        if (width != height) {
            side = 2 * Math.round(side * RECTANGLE_SCALE / 2).toNumber();
        }
        return [side, (width - side) / 2, (height - side) / 2];
    }

    // The point of the ring of 60 slots, slot 0 at 12 o'clock and clockwise, at a radius; both
    // in fractions of the face's side, from its square's top left corner.
    function slotPoint(slot as Number, radius as Float) as [Float, Float] {
        var turn = slot * Math.PI / 30;
        return [(0.5 + radius * Math.sin(turn)).toFloat(), (0.5 - radius * Math.cos(turn)).toFloat()];
    }

    // The radius of a seconds print: like feet, even slots outside the track, odd ones inside.
    function printRadius(slot as Number) as Float {
        return TRACK + (slot % 2 == 0 ? GAIT : -GAIT);
    }

    // The point the time is drawn at, centred both ways, on a screen of width x height: the middle
    // of the face across, TIME_Y of its side down (frame).
    function timeCentre(width as Number, height as Number) as [Number, Number] {
        return centreAt(TIME_Y, width, height);
    }

    // The point the date is drawn at, centred both ways: the middle of the face across, DATE_Y of
    // its side down.
    function dateCentre(width as Number, height as Number) as [Number, Number] {
        return centreAt(DATE_Y, width, height);
    }

    // The middle of the face across, `down` of its side down, on a screen of width x height.
    function centreAt(down as Float, width as Number, height as Number) as [Number, Number] {
        var face = frame(width, height);
        return [face[1] + face[0] / 2, face[2] + Math.round(down * face[0]).toNumber()];
    }

    // Where a cell of `size` pixels starts, for its centre to be at a fraction of the face's side,
    // along an axis on which the face's square starts at `origin` (frame).
    function corner(centre as Float, side as Number, origin as Number, size as Number) as Number {
        return origin + Math.round(centre * side - size / 2.0).toNumber();
    }

}
