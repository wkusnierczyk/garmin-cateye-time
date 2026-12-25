using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.WatchUi;

import Toybox.Lang;


// The face's settings on the watch, what App.getSettingsView() returns in every edition: the
// watch's own menu, a row for each setting with its value under its name. Select steps to the
// next value. The phone and the watch read and write the same properties. With the seconds paws
// off, the trail's own settings leave the menu, and come back when the paws are on again (the
// phone's list keeps them, inactive; owner, 18 December 2026, issue #41). On a screen with no paws
// (Settings.pawsOnScreen), Seconds paws leaves it too, with the trail's; on a MIP screen, whose
// irises are flat (Settings.flatIrises), Intensity (issue #71). After the settings, About
// (issue #51), which is no setting: Credits as its sub-label, saying that it leads to a page rather
// than holding a value; select opens the About page (About.mc), which loads its texts only while it
// is open. The development build's rows follow it.
class SettingsMenu extends WatchUi.Menu2 {

    static const PAWS = "secondsPaws";
    static const INTENSITY = "intensity";
    // The settings of the trail, which the menu shows only with the paws on.
    static const TRAIL = ["trailLength", "trailColour", "leaderColour"] as Array<String>;

    private var _options as Array<Option>;
    // The settings the menu has rows for, in its order.
    private var _shown as Array<Option> = [] as Array<Option>;

    function initialize() {
        Menu2.initialize({ :title => Application.loadResource(Rez.Strings.AppName) as String });
        _options = Options.all();
        fill();
    }

    // The settings shown: every one, but the trail's while the paws are off, on a screen with no
    // paws neither the trail's nor Seconds paws, and on a MIP screen not Intensity.
    static function shown(options as Array<Option>) as Array<Option> {
        var screen = Settings.pawsOnScreen();
        var flat = Settings.flatIrises();
        var paws = screen;
        for (var i = 0; i < options.size(); i++) {
            if (options[i].key.equals(PAWS)) {
                paws = screen && options[i].read() == 1;
            }
        }
        var rows = [] as Array<Option>;
        for (var i = 0; i < options.size(); i++) {
            var key = options[i].key;
            if ((paws || TRAIL.indexOf(key) < 0) && (screen || !key.equals(PAWS))
                && !(flat && key.equals(INTENSITY))) {
                rows.add(options[i]);
            }
        }
        return rows;
    }

    // The rows of the settings shown, About, then any rows a build adds after them.
    private function fill() as Void {
        _shown = shown(_options);
        for (var i = 0; i < _shown.size(); i++) {
            var option = _shown[i];
            addItem(new WatchUi.MenuItem(
                Application.loadResource(option.name) as String, valueOf(option), option.key, null));
        }
        addItem(new WatchUi.MenuItem(Application.loadResource(Rez.Strings.AboutTitle) as String,
            Application.loadResource(Rez.Strings.AboutSubLabel) as String, About.ID, null));
        addRows();
    }

    // The page select on a row opens: About's; null for a setting's row, which select steps. Apart
    // from onSelect so that a test can check the routing: a watch face's tests may not push a view.
    static function pageFor(key as String) as [AboutView, AboutDelegate] or Null {
        if (!key.equals(About.ID)) {
            return null;
        }
        var view = new AboutView(false);
        return [view, new AboutDelegate(view)];
    }

    // The rows a build adds after the settings' (the development build's).
    function addRows() as Void {
    }

    // Every row's value again, after a change here or on the phone. When the paws were turned on or
    // off, the menu is made again with the trail's rows in or out, the focus on the paws' row.
    function refresh() as Void {
        if (shown(_options).size() != _shown.size()) {
            // deleteItem gives null once the index is past the last row.
            while (deleteItem(0) != null) {
            }
            fill();
            var at = findItemById(PAWS);
            if (at >= 0) {
                setFocus(at);
            }
            return;
        }
        for (var i = 0; i < _shown.size(); i++) {
            var item = getItem(i);
            if (item != null) {
                item.setSubLabel(valueOf(_shown[i]));
            }
        }
    }

    // Stores the next value of the setting with this key.
    function step(key as String) as Void {
        for (var i = 0; i < _options.size(); i++) {
            var option = _options[i];
            if (option.key.equals(key)) {
                var next = option.after(option.read());
                Properties.setValue(key, option.isSwitch ? next == 1 : next);
            }
        }
    }

    private function valueOf(option as Option) as String {
        return Application.loadResource(option.values[option.read()]) as String;
    }

}


class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as SettingsMenu;
    private var _changed as Method() as Void;

    // changed: what to call after a step. The system reports only the phone's changes.
    function initialize(menu as SettingsMenu, changed as Method() as Void) {
        Menu2InputDelegate.initialize();
        _menu = menu;
        _changed = changed;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        var page = SettingsMenu.pageFor(key);
        if (page != null) {
            WatchUi.pushView(page[0], page[1], WatchUi.SLIDE_IMMEDIATE);
            return;
        }
        _menu.step(key);
        _changed.invoke();
    }

}
