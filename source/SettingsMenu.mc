using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.WatchUi;

import Toybox.Lang;


// The face's settings on the watch, what App.getSettingsView() returns in every edition: the
// watch's own menu, a row for each setting with its value under its name. Select steps to the
// next value. The phone and the watch read and write the same properties.
class SettingsMenu extends WatchUi.Menu2 {

    private var _options as Array<Option>;

    function initialize() {
        Menu2.initialize({ :title => Application.loadResource(Rez.Strings.AppName) as String });
        _options = Options.all();
        for (var i = 0; i < _options.size(); i++) {
            var option = _options[i];
            addItem(new WatchUi.MenuItem(
                Application.loadResource(option.name) as String, valueOf(option), option.key, null));
        }
    }

    // Every row's value again, after a change here or on the phone.
    function refresh() as Void {
        for (var i = 0; i < _options.size(); i++) {
            var item = getItem(i);
            if (item != null) {
                item.setSubLabel(valueOf(_options[i]));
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
        _menu.step(item.getId() as String);
        _changed.invoke();
    }

}
