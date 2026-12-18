using Toybox.Graphics;

import Toybox.Lang;


// What always-on draws (design/DESIGN.md §10): the hour over the minutes, two digits each, in the
// Time colour setting's colour, and between them, in place of a colon, the face's two eyes in the
// iris's colour, as open as the Eyes setting has them, with the Pupils setting's pupils in black;
// over all of it the veil, the checkerboard that swaps every minute (AlwaysOn).
//
// The layout is read off the fonts, which tools/make-artwork.py draws per resolution for it: the
// digits' line is as high as their ink and every digit as wide as the widest, centred in it; the
// eyes' line holds the gaps between them and the rows; the veil is a little larger than the
// block. So the block is centred on the screen and stands still whatever the time, and nothing of
// its size is written here. tools/check-always-on.py lays a day of it out the same way.
//
// Made once for a scene, at its first always-on update (Scene.alwaysOn), and kept with it: made
// again, with the scene, when a setting changes.
class AlwaysOnScene {

    // The digits' light grey, with Time colour Light grey: always-on's own, lighter than the
    // awake face's Settings.TIME_GREY.
    static const GREY = 0xA8A8A8;

    var digits as Graphics.FontType;
    var eyes as Graphics.FontType;
    var veil as Graphics.FontType;
    // The top left corners of the cells: both rows start at rowX, the hour at hourY, the minutes
    // at minuteY; the eyes at (eyesX, eyesY); the veil at (veilX, veilY), before AlwaysOn.start
    // moves it for the minute.
    var rowX as Number;
    var hourY as Number;
    var minuteY as Number;
    var eyesX as Number;
    var eyesY as Number;
    var veilX as Number;
    var veilY as Number;
    // The digits' colour and the eyes'; the eyes' glyphs, the pair filled and their pupils.
    var digitsColour as Number;
    var eyesColour as Number;
    var fill as String;
    var pupils as String;

    function initialize(dc as Graphics.Dc, settings as Settings) {
        digits = Glyphs.load(Rez.Fonts.AlwaysOnDigits);
        eyes = Glyphs.load(Rez.Fonts.AlwaysOnEyes);
        veil = Glyphs.load(Rez.Fonts.Veil);
        var middle = dc.getWidth() / 2;
        var centre = dc.getHeight() / 2;
        var ink = dc.getFontHeight(digits);
        var block = 2 * ink + dc.getFontHeight(eyes);
        hourY = centre - block / 2;
        eyesY = hourY + ink;
        minuteY = hourY + block - ink;
        rowX = middle - dc.getTextWidthInPixels("00", digits) / 2;
        eyesX = middle - dc.getTextWidthInPixels("A", eyes) / 2;
        veilX = middle - dc.getTextWidthInPixels("A", veil) / 2;
        veilY = centre - dc.getFontHeight(veil) / 2;
        digitsColour = settings.timeColourOr(GREY);
        eyesColour = Settings.IRIS_MIDDLES[settings.iris];
        fill = fillGlyph(settings.openness);
        pupils = pupilGlyph(settings.pupil);
    }

    // The eyes' font holds the pair filled for each openness from A, Sleepy to Wide, and the pair's
    // pupils for each pupil from E, Slit to Wide, all in the one cell, at the same place: only the
    // lids and the pupils change, as on the face. A pupil reaching past a narrower eye's edge is
    // drawn in black on black there, and ends at the cell, clear of the rows.
    static function fillGlyph(openness as Eyes.Openness) as String {
        return ('A'.toNumber() + openness).toChar().toString();
    }

    static function pupilGlyph(pupil as Eyes.Pupil) as String {
        return ('E'.toNumber() + pupil).toChar().toString();
    }

    // hour: two digits (Clock.stackedHour).
    function draw(dc as Graphics.Dc, hour as String, minute as Number) as Void {
        dc.setColor(digitsColour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(rowX, hourY, digits, hour, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(rowX, minuteY, digits, minute.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(eyesColour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(eyesX, eyesY, eyes, fill, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(eyesX, eyesY, eyes, pupils, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(AlwaysOn.start(veilX, veilY, minute), veilY, veil, "A", Graphics.TEXT_JUSTIFY_LEFT);
    }

}
