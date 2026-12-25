using Toybox.Graphics;
using Toybox.Math;

import Toybox.Lang;


// What always-on draws (design/DESIGN.md §10): on one row, the face's two eyes in the eye colour's
// flat version (EyeColour.eyeHues: Split's each eye its own, a rainbow's yellow), as open as the Eyes
// setting has them, with the Pupils setting's pupils in black, and the
// time trailing them, H:MM as the awake face writes it, in the Time colour setting's colour; over
// all of it the veil, the checkerboard that swaps every minute (AlwaysOn).
//
// The layout is read off the fonts, which tools/make-artwork.py draws per resolution for it: the
// eyes' cell holds the pair and the space to the time on its right; the digits' line is as high
// as their ink and every digit as wide as the widest, centred in it; the veil is a little larger
// than the block. The block, the eyes' cell and the widest time, HH:MM, is centred on the screen,
// and the time starts at the eyes' cell's right edge, so the eyes never move: an H:MM time leaves
// the block a little left of centre. Nothing of its size is written here.
// tools/check-always-on.py lays a day of it out the same way.
//
// Made once for a scene, at its first always-on update (Scene.alwaysOn), and kept with it: made
// again, with the scene, when a setting changes.
class AlwaysOnScene {

    // The digits' light grey, with Time colour Light grey: always-on's own, lighter than the
    // awake face's Settings.TIME_GREY.
    static const GREY = 0xA8A8A8;
    // The veil: two copies of its one glyph side by side, which tools/make-artwork.py draws as half
    // the mask, since a glyph cannot be wider than 255 px (VEIL_PIECES there).
    static const VEIL = "AA";
    // The space from the eyes' ink to the time, of the digits' line: tools/make-artwork.py's
    // ALWAYS_ON_SPACE (make check-settings holds the two equal). Split's eyes are told apart by it:
    // the pair's ink is the eyes' cell less this space, and the gap between the eyes its middle.
    static const SPACE = 0.26;

    var digits as Graphics.FontType;
    var eyes as Graphics.FontType;
    var veil as Graphics.FontType;
    // The top left corners of the cells: the eyes at (eyesX, eyesY); the time from (timeX, timeY);
    // the veil at (veilX, veilY), before AlwaysOn.start moves it for the minute.
    var eyesX as Number;
    var eyesY as Number;
    var timeX as Number;
    var timeY as Number;
    var veilX as Number;
    var veilY as Number;
    // A digit's cell and the colon's, wide: where the colon and the minutes go after the hour.
    var cell as Number;
    var colon as Number;
    // Where the left eye's colour ends and the right's starts: the middle of the gap between them.
    var split as Number;
    // The digits' colour and each eye's, left then right, as the colour's hue has them (colours);
    // the eyes' glyphs, the pair filled and their pupils.
    var digitsColour as Number = 0;
    var eyesColours as [Number, Number] = [0, 0];
    var fill as String;
    var pupils as String;
    private var _settings as Settings;
    // The hue the colours are of, -1 before the first (colours).
    private var _hue as Number = -1;

    function initialize(dc as Graphics.Dc, settings as Settings) {
        digits = Glyphs.load(Rez.Fonts.AlwaysOnDigits);
        eyes = Glyphs.load(Rez.Fonts.AlwaysOnEyes);
        veil = Glyphs.load(Rez.Fonts.Veil);
        var middle = dc.getWidth() / 2;
        var centre = dc.getHeight() / 2;
        cell = dc.getTextWidthInPixels("0", digits);
        colon = dc.getTextWidthInPixels(":", digits);
        var pair = dc.getTextWidthInPixels("A", eyes);
        eyesX = middle - (pair + 4 * cell + colon) / 2;
        eyesY = centre - dc.getFontHeight(eyes) / 2;
        timeX = eyesX + pair;
        timeY = centre - dc.getFontHeight(digits) / 2;
        veilX = middle - dc.getTextWidthInPixels(VEIL, veil) / 2;
        veilY = centre - dc.getFontHeight(veil) / 2;
        split = eyesX + (pair - Math.round(dc.getFontHeight(digits) * SPACE).toNumber()) / 2;
        _settings = settings;
        fill = fillGlyph(settings.openness);
        pupils = pupilGlyph(settings.pupil);
        colours();
    }

    // The digits' and the eyes' colours, worked out again when the colour's hue has changed
    // (Adaptive, Changing: Settings.setHue), else kept.
    function colours() as Void {
        var colour = _settings.colour;
        if (colour.hue != _hue) {
            _hue = colour.hue;
            digitsColour = _settings.timeColourOr(GREY);
            var hues = colour.eyeHues();
            eyesColours = [colour.colourOf(hues[0]), colour.colourOf(hues[1])];
        }
    }

    // The eyes' font holds the pair filled for each openness from A, Sleepy to Wide, and the pair's
    // pupils for each pupil from E, Slit to Wide, all in the one cell, at the same place: only the
    // lids and the pupils change, as on the face. A pupil reaching past a narrower eye's edge is
    // drawn in black on black there.
    static function fillGlyph(openness as Eyes.Openness) as String {
        return ('A'.toNumber() + openness).toChar().toString();
    }

    static function pupilGlyph(pupil as Eyes.Pupil) as String {
        return ('E'.toNumber() + pupil).toChar().toString();
    }

    // Where the colon goes for an hour as the watch shows it (Clock.shownHour): after one digit's
    // cell, or two.
    function colonX(hour as Number) as Number {
        return timeX + (hour < 10 ? cell : 2 * cell);
    }

    // hour: as the watch shows it, 0 to 23 or 1 to 12 (Clock.shownHour). The time is Clock.text's
    // H:MM, drawn in three pieces where its one text would put them, so that only the hour's and
    // the minutes' texts are made at each update, as before (the colon is a constant).
    function draw(dc as Graphics.Dc, hour as Number, minute as Number) as Void {
        colours();
        var x = colonX(hour);
        dc.setColor(digitsColour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(timeX, timeY, digits, hour.format("%d"), Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(x, timeY, digits, ":", Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + colon, timeY, digits, minute.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
        var left = eyesColours[0];
        var right = eyesColours[1];
        dc.setColor(left, Graphics.COLOR_TRANSPARENT);
        if (left == right) {
            dc.drawText(eyesX, eyesY, eyes, fill, Graphics.TEXT_JUSTIFY_LEFT);
        } else {
            // Split: the one glyph twice, each clipped to its eye. The same pixels lit as with one
            // colour (make check-always-on counts them).
            var height = dc.getFontHeight(eyes);
            dc.setClip(eyesX, eyesY, split - eyesX, height);
            dc.drawText(eyesX, eyesY, eyes, fill, Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(right, Graphics.COLOR_TRANSPARENT);
            dc.setClip(split, eyesY, timeX - split, height);
            dc.drawText(eyesX, eyesY, eyes, fill, Graphics.TEXT_JUSTIFY_LEFT);
            dc.clearClip();
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(eyesX, eyesY, eyes, pupils, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(AlwaysOn.start(veilX, veilY, minute), veilY, veil, VEIL, Graphics.TEXT_JUSTIFY_LEFT);
    }

}
