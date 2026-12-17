using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// The two cat eyes (design/DESIGN.md §5), each drawn in one cell: the iris, the pupil's glyph
// over it in black, and over both the lids' glyph, which covers everything outside the eye in
// black. So the lids close over the iris and never squash it, and every edge is smooth. The
// black reaches to the cell's corners: draw the eyes before anything that may touch them.
class Eyes {

    enum Iris {
        AMBER = 0,
        GREEN = 1,
        BLUE = 2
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
    private var _irises as Array<WatchUi.BitmapResource or Graphics.BitmapReference>;
    private var _lids as Graphics.FontType;
    private var _pupils as Graphics.FontType;
    private var _pupil as Pupil;

    function initialize(iris as Iris, openness as Openness, pupil as Pupil) {
        var irises = [
            [Rez.Drawables.IrisAmberLeft, Rez.Drawables.IrisAmberRight],
            [Rez.Drawables.IrisGreenLeft, Rez.Drawables.IrisGreenRight],
            [Rez.Drawables.IrisBlueLeft, Rez.Drawables.IrisBlueRight]
        ][iris] as Array<ResourceId>;
        var lids = [Rez.Fonts.LidsSleepy, Rez.Fonts.LidsRelaxed, Rez.Fonts.LidsAlert, Rez.Fonts.LidsWide];
        _irises = [
            WatchUi.loadResource(irises[0]) as WatchUi.BitmapResource or Graphics.BitmapReference,
            WatchUi.loadResource(irises[1]) as WatchUi.BitmapResource or Graphics.BitmapReference
        ];
        _lids = Glyphs.load(lids[openness]);
        _pupils = Glyphs.load(Rez.Fonts.Pupils);
        _pupil = pupil;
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
