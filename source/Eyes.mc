using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// The two cat eyes (design/DESIGN.md §5), each drawn in one cell: the iris, the pupil's glyph
// over it in black, and over both the lids' glyph, which covers everything outside the eye in
// black. So the lids close over the iris and never squash it, and every edge is smooth. The
// black reaches to the cell's corners: draw the eyes before anything that may touch them.
//
// The irises are bitmaps of the right eye, one per hue and intensity, and for a rainbow per pupil
// too, so that its first band is against the pupil (§5.5; tools/make-artwork.py); the left eye's is
// the right one's mirror, made when they are loaded (mirrored). Only the colour shown is loaded;
// Adaptive and Changing load another when their hue changes (follow).
class Eyes {

    // The Eye colour setting's values (§5.5, §11).
    enum Iris {
        AMBER = 0,
        GREEN = 1,
        BLUE = 2,
        RED_RAINBOW = 3,
        VIOLET_RAINBOW = 4,
        SPLIT = 5,
        ADAPTIVE = 6,
        CHANGING = 7
    }

    enum Openness {
        SLEEPY = 0,
        RELAXED = 1,
        ALERT = 2,
        WIDE_OPEN = 3
    }

    enum Pupil {
        SLIT = 0,
        NARROW = 1,
        MEDIUM = 2,
        ROUND = 3
    }

    // Left, then right, as in the fonts.
    private var _irises as Array<Graphics.BitmapType> = [] as Array<Graphics.BitmapType>;
    private var _lids as Graphics.FontType;
    private var _pupils as Graphics.FontType;
    private var _pupil as Pupil;
    private var _colour as EyeColour;
    // The hue the irises loaded are of (EyeColour.hue), for follow, and their bitmaps' ids.
    private var _hue as Hues.Hue;
    private var _loaded as [ResourceId, ResourceId] or Null = null;

    function initialize(colour as EyeColour, openness as Openness, pupil as Pupil) {
        var lids = [Rez.Fonts.LidsSleepy, Rez.Fonts.LidsRelaxed, Rez.Fonts.LidsAlert, Rez.Fonts.LidsWide];
        _lids = Glyphs.load(lids[openness]);
        _pupils = Glyphs.load(Rez.Fonts.Pupils);
        _pupil = pupil;
        _colour = colour;
        _hue = colour.hue;
        load();
    }

    // Loads the irises again if the colour's hue has changed since (Adaptive, Changing): the old pair
    // let go first, so that the two are never in memory together.
    function follow() as Void {
        if (_colour.hue != _hue) {
            _hue = _colour.hue;
            _irises = [] as Array<Graphics.BitmapType>;
            load();
        }
    }

    // The ids of the irises loaded, left then right (irisesOf), for the tests (left out of a release
    // build).
    (:debug)
    function loadedIrises() as [ResourceId, ResourceId] or Null {
        return _loaded;
    }

    private function load() as Void {
        var ids = irisesOf(_colour, _pupil);
        _loaded = ids;
        var right = WatchUi.loadResource(ids[1]) as WatchUi.BitmapResource or Graphics.BitmapReference;
        var left = mirrored(ids[0] == ids[1] ? right
            : WatchUi.loadResource(ids[0]) as WatchUi.BitmapResource or Graphics.BitmapReference);
        _irises = [left, right];
    }

    // The left eye's iris: the right eye's bitmap mirrored (tools/make-artwork.py draws the right
    // eye's alone, as the left is its exact mirror, which halves the build), once, into a bitmap of
    // its own, so that every draw is a plain copy. A column at a time, each clipped to its mirror
    // column: drawBitmap2's transform takes no bitmap with a palette, which monkeyc gives the irises.
    // The copy is in the screen's own format (16 bits a pixel on the AMOLED watches, the 64 colours on
    // MIP), which the right eye's colours are rounded to on the screen anyway: the two eyes are the
    // same on the watch. (The simulator's window, of 24 bits, shows the left eye's rounding, up to two
    // levels of 8 in a channel. A copy made from the bitmap itself, :bitmapResource, drew the eyes
    // wrong in the simulator.) The bitmap itself is kept, not its reference: the graphics pool may
    // purge a buffered bitmap it holds by reference alone, and never restores one (the SDK's Core
    // Topics, Graphics, "Buffered Bitmaps and the Graphics Pool"); an object got from the reference is
    // locked in the pool while it is held.
    static function mirrored(
        right as WatchUi.BitmapResource or Graphics.BitmapReference
    ) as Graphics.BufferedBitmap {
        var width = right.getWidth();
        var height = right.getHeight();
        var made = Graphics.createBufferedBitmap({ :width => width, :height => height }).get()
            as Graphics.BufferedBitmap;
        var dc = made.getDc();
        for (var x = 0; x < width; x++) {
            // The right eye's column x goes to the left eye's width - 1 - x.
            dc.setClip(width - 1 - x, 0, 1, height);
            dc.drawBitmap(width - 1 - 2 * x, 0, right);
        }
        dc.clearClip();
        return made;
    }

    // The bitmaps of a colour's irises, the right eye's, for the left eye then the right (the left
    // drawn mirrored): a rainbow's for the pupil, else each eye's hue's (EyeColour.eyeHues), at the
    // colour's intensity. On MIP Saturated's ids name a stand-in (tools/make-artwork.py), never asked
    // for, as a MIP colour is never saturated.
    static function irisesOf(colour as EyeColour, pupil as Pupil) as [ResourceId, ResourceId] {
        if (colour.isRainbow()) {
            var id = rainbows(colour.saturated)[(colour.iris - RED_RAINBOW) * 4 + pupil];
            return [id, id];
        }
        var hues = colour.eyeHues();
        var all = colour.saturated ? saturatedHues() : softHues();
        return [all[hues[0]], all[hues[1]]];
    }

    // Each hue's iris, in the order of Hues.Hue.
    private static function softHues() as Array<ResourceId> {
        var r = Rez.Drawables;
        return [r.IrisRedSoft, r.IrisAmberSoft, r.IrisYellowSoft, r.IrisGreenSoft, r.IrisBlueSoft,
            r.IrisVioletSoft, r.IrisPinkSoft] as Array<ResourceId>;
    }

    private static function saturatedHues() as Array<ResourceId> {
        var r = Rez.Drawables;
        return [r.IrisRedSaturated, r.IrisAmberSaturated, r.IrisYellowSaturated, r.IrisGreenSaturated,
            r.IrisBlueSaturated, r.IrisVioletSaturated, r.IrisPinkSaturated] as Array<ResourceId>;
    }

    // The rainbows: Red pupil's for each pupil, Slit to Wide, then Violet pupil's.
    private static function rainbows(saturated as Boolean) as Array<ResourceId> {
        var r = Rez.Drawables;
        if (saturated) {
            return [r.RainbowRedSlitSaturated, r.RainbowRedNarrowSaturated, r.RainbowRedMediumSaturated,
                r.RainbowRedWideSaturated, r.RainbowVioletSlitSaturated, r.RainbowVioletNarrowSaturated,
                r.RainbowVioletMediumSaturated, r.RainbowVioletWideSaturated] as Array<ResourceId>;
        }
        return [r.RainbowRedSlitSoft, r.RainbowRedNarrowSoft, r.RainbowRedMediumSoft, r.RainbowRedWideSoft,
            r.RainbowVioletSlitSoft, r.RainbowVioletNarrowSoft, r.RainbowVioletMediumSoft, r.RainbowVioletWideSoft
        ] as Array<ResourceId>;
    }

    function draw(dc as Graphics.Dc, lids as [Blink.Lid, Blink.Lid]) as Void {
        var frame = Layout.frame(dc.getWidth(), dc.getHeight());
        var side = frame[0];
        var top = Layout.corner(Layout.EYE_Y, side, frame[2], dc.getFontHeight(_lids));
        var width = dc.getTextWidthInPixels("A", _lids);
        for (var eye = 0; eye < 2; eye++) {
            var left = Layout.corner(0.5 + (eye == 0 ? -Layout.EYE_X : Layout.EYE_X), side, frame[1], width);
            dc.drawBitmap(left, top, _irises[eye]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(left, top, _pupils, glyph(_pupil, eye), Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(left, top, _lids, glyph(lids[eye], eye), Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // The character of a shape for the left eye, 0, or the right, 1: the fonts hold the two
    // eyes of each shape side by side, from A on.
    static function glyph(shape as Number, eye as Number) as String {
        return ('A'.toNumber() + shape * 2 + eye).toChar().toString();
    }

}
