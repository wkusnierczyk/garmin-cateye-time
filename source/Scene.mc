using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// One font's glyphs and the places they are drawn at, each place the top left corner of the
// glyph's cell, worked out once from the point its centre goes to.
class Glyphs {

    private var _font as Graphics.FontType;
    private var _xs as Array<Number>;
    private var _ys as Array<Number>;

    // centres are fractions of the face's side, from its square's top left corner (Layout.frame).
    function initialize(font as ResourceId, dc as Graphics.Dc, centres as Array<[Float, Float]>) {
        _font = load(font);
        var frame = Layout.frame(dc.getWidth(), dc.getHeight());
        var side = frame[0];
        // Every cell of a font is as wide as the next, and as high as the line.
        var width = dc.getTextWidthInPixels("A", _font);
        var height = dc.getFontHeight(_font);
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

    function draw(dc as Graphics.Dc, place as Number, text as String) as Void {
        dc.drawText(_xs[place], _ys[place], _font, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

}


// What the face draws with, prepared for one state of the settings: the fonts, loaded
// and placed, and the colours of the fading trail. Made again when a setting changes.
//
// With the seconds paws off (§11), the trail's font is not loaded, nor its places and colours
// worked out: prints is null, and shades and slots are empty. With the time off, its font is not
// loaded: digits is null; always-on has fonts of its own. With the date off, its font is not
// loaded: dateFont is null.
class Scene {

    var settings as Settings;
    var eyes as Eyes;
    var prints as Glyphs?;
    var ticks as Glyphs;
    var nose as Glyphs;
    // The time's font, null with the time off, and the point its text is centred on
    // (Layout.timeCentre).
    var digits as Graphics.FontType?;
    var time as [Number, Number];
    // The date's font, null with the date off, and the point its text is centred on
    // (Layout.dateCentre).
    var dateFont as Graphics.FontType?;
    var date as [Number, Number];
    // The trail's colours by age, the newest print's first.
    var shades as Array<Number>;
    // The character of each slot's glyph, which the fonts count on from '0'.
    var slots as Array<String>;
    // What always-on draws, made at the first always-on update (alwaysOn).
    private var _alwaysOn as AlwaysOnScene? = null;

    function initialize(from as Settings, dc as Graphics.Dc) {
        settings = from;
        eyes = new Eyes(from.colour, from.openness, from.pupil);

        slots = [] as Array<String>;
        shades = [] as Array<Number>;
        if (from.paws) {
            var steps = [] as Array<[Float, Float]>;
            for (var slot = 0; slot < Trail.SLOTS; slot++) {
                steps.add(Layout.slotPoint(slot, Layout.printRadius(slot)));
                slots.add(('0'.toNumber() + slot).toChar().toString());
            }
            prints = new Glyphs(Rez.Fonts.Prints, dc, steps);
            shades = Trail.shades(from.trailColour, from.leaderColour, from.trail);
        }

        var tickPlaces = [] as Array<[Float, Float]>;
        for (var slot = 0; slot < Trail.SLOTS; slot += 5) {
            tickPlaces.add(Layout.slotPoint(slot, slot == 0 ? Layout.TICK_TOP : Layout.TICKS));
        }
        ticks = new Glyphs(Rez.Fonts.Ticks, dc, tickPlaces);
        nose = new Glyphs(Rez.Fonts.Nose, dc, [[0.5, Layout.NOSE_Y]] as Array<[Float, Float]>);

        if (from.time) {
            digits = Glyphs.load(Rez.Fonts.Digits);
        }
        time = Layout.timeCentre(dc.getWidth(), dc.getHeight());
        if (from.date) {
            dateFont = Glyphs.load(Rez.Fonts.Date);
        }
        date = Layout.dateCentre(dc.getWidth(), dc.getHeight());
    }

    // What always-on draws, for these settings: its fonts loaded and its places worked out once,
    // at the first always-on update, so that a face that never goes to always-on never loads them.
    function alwaysOn(dc as Graphics.Dc) as AlwaysOnScene {
        var made = _alwaysOn;
        if (made == null) {
            made = new AlwaysOnScene(dc, settings);
            _alwaysOn = made;
        }
        return made;
    }

    // Whether always-on's scene has been made, for the tests (left out of a release build).
    (:debug)
    function madeAlwaysOn() as Boolean {
        return _alwaysOn != null;
    }

}
