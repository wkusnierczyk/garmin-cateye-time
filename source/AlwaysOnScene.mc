using Toybox.Graphics;

import Toybox.Lang;


// What always-on draws (design/DESIGN.md §10): the hour over the minutes, two digits each, and
// between them, in place of a colon, the face's two eyes in the iris's colour, with their slit
// pupils in black; over all of it the veil, the checkerboard that swaps every minute (AlwaysOn).
//
// The layout is read off the fonts, which tools/make-artwork.py draws per resolution for it: the
// digits' line is as high as their ink and every digit as wide as the widest, centred in it; the
// eyes' line holds the gaps between them and the rows; the veil is a little larger than the
// block. So the block is centred on the screen and stands still whatever the time, and nothing of
// its size is written here. tools/check-always-on.py lays a day of it out the same way.
//
// Made once for a scene, at its first always-on update (Scene.alwaysOn), and kept with it.
class AlwaysOnScene {

    // The digits' light grey.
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

    function initialize(dc as Graphics.Dc) {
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
    }

    // hour: two digits (Clock.stackedHour); colour: the eyes', the iris's (Settings.IRIS_MIDDLES).
    function draw(dc as Graphics.Dc, hour as String, minute as Number, colour as Number) as Void {
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(rowX, hourY, digits, hour, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(rowX, minuteY, digits, minute.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(eyesX, eyesY, eyes, "A", Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(eyesX, eyesY, eyes, "B", Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(AlwaysOn.start(veilX, veilY, minute), veilY, veil, "A", Graphics.TEXT_JUSTIFY_LEFT);
    }

}
