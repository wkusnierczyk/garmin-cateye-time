using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// One font's glyphs and the places they are drawn at, each place the top left corner of the
// glyph's cell, worked out once from the point its centre goes to.
class Glyphs {

    private var _font as Graphics.FontType;
    private var _xs as Array<Number>;
    private var _ys as Array<Number>;
    private var _half as [Number, Number];

    // centres are fractions of the face's side, from its square's top left corner (Layout.frame).
    function initialize(font as ResourceId, dc as Graphics.Dc, centres as Array<[Float, Float]>) {
        _font = load(font);
        var frame = Layout.frame(dc.getWidth(), dc.getHeight());
        var side = frame[0];
        // Every cell of a font is as wide as the next, and as high as the line.
        var width = dc.getTextWidthInPixels("A", _font);
        var height = dc.getFontHeight(_font);
        _half = [width / 2, height / 2];
        _xs = new [centres.size()] as Array<Number>;
        _ys = new [centres.size()] as Array<Number>;
        for (var i = 0; i < centres.size(); i++) {
            _xs[i] = Layout.corner(centres[i][0], side, frame[1], width);
            _ys[i] = Layout.corner(centres[i][1], side, frame[2], height);
        }
    }

    // The font itself rather than the reference loadResource gives, which would be resolved
    // again for every glyph drawn.
    static function load(font as ResourceId) as Graphics.FontType {
        var loaded = WatchUi.loadResource(font);
        if (loaded instanceof Graphics.FontReference) {
            return loaded.get() as Graphics.FontType;
        }
        return loaded as Graphics.FontType;
    }

    // The middle of a place's cell.
    function middle(place as Number) as [Number, Number] {
        return [_xs[place] + _half[0], _ys[place] + _half[1]];
    }

    function draw(dc as Graphics.Dc, place as Number, text as String) as Void {
        dc.drawText(_xs[place], _ys[place], _font, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

}


// What the face draws with, prepared for one state of the settings: the fonts, loaded
// and placed, and the colours of the fading trail. Made again when a setting changes.
class Scene {

    var settings as Settings;
    var eyes as Eyes;
    var prints as Glyphs;
    var hours as Glyphs;
    var minutes as Glyphs;
    var ticks as Glyphs;
    var nose as Glyphs;
    // The always-on mask's font (AlwaysOn).
    var veil as Graphics.FontType;
    // The trail's colours by age, the newest print's first.
    var shades as Array<Number>;
    // The character of each slot's glyph, which the fonts count on from '0'.
    var slots as Array<String>;

    function initialize(from as Settings, dc as Graphics.Dc) {
        settings = from;
        var ring = from.ring;
        eyes = new Eyes(from.iris, from.openness, from.pupil);

        var steps = [] as Array<[Float, Float]>;
        var hourPlaces = [] as Array<[Float, Float]>;
        var minutePlaces = [] as Array<[Float, Float]>;
        slots = [] as Array<String>;
        for (var slot = 0; slot < Trail.SLOTS; slot++) {
            steps.add(Layout.slotPoint(slot, Layout.printRadius(slot, ring)));
            hourPlaces.add(Layout.slotPoint(slot, Layout.hourRadius(ring)));
            minutePlaces.add(Layout.slotPoint(slot, Layout.minuteRadius(ring)));
            slots.add(('0'.toNumber() + slot).toChar().toString());
        }
        prints = new Glyphs(Rez.Fonts.Prints, dc, steps);
        hours = new Glyphs(ring ? Rez.Fonts.RingHour : Rez.Fonts.Hands, dc, hourPlaces);
        minutes = new Glyphs(ring ? Rez.Fonts.RingMinute : Rez.Fonts.Hands, dc, minutePlaces);

        var tickPlaces = [] as Array<[Float, Float]>;
        for (var slot = 0; slot < Trail.SLOTS; slot += 5) {
            tickPlaces.add(Layout.slotPoint(slot, slot == 0 ? Layout.TICK_TOP : Layout.TICKS));
        }
        ticks = new Glyphs(Rez.Fonts.Ticks, dc, tickPlaces);
        nose = new Glyphs(Rez.Fonts.Nose, dc, [[0.5, Layout.NOSE_Y]] as Array<[Float, Float]>);

        veil = Glyphs.load(Rez.Fonts.Veil);
        shades = Trail.shades(from.trailColour, from.leaderColour, from.trail);
    }

}
