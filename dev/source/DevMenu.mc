using Toybox.Application.Properties;
using Toybox.WatchUi;

import Toybox.Lang;


// The development build's menu on the watch, what DevApp.getSettingsView returns: the face's own
// (SettingsMenu), then the build's rows: the edition switch, the measurements screens, and a
// reset of the measurements, which starts a day of measurement.
class DevMenu extends SettingsMenu {

    static const EDITION = "devEdition";
    static const MEASUREMENTS = "devMeasurements";
    static const RESET = "devReset";

    function initialize() {
        SettingsMenu.initialize();
    }

    // After the settings' rows, also when the menu is made again (SettingsMenu.refresh).
    function addRows() as Void {
        addItem(new WatchUi.MenuItem("Edition", Dev.editionName(), EDITION, null));
        addItem(new WatchUi.MenuItem("Measurements", "What the watch measured", MEASUREMENTS, null));
        addItem(new WatchUi.MenuItem("Reset measurements", since(), RESET, null));
    }

    function refresh() as Void {
        SettingsMenu.refresh();
        var at = findItemById(EDITION);
        if (at >= 0) {
            (getItem(at) as WatchUi.MenuItem).setSubLabel(Dev.editionName());
        }
        at = findItemById(RESET);
        if (at >= 0) {
            (getItem(at) as WatchUi.MenuItem).setSubLabel(since());
        }
    }

    // When the measurements started, as the reset row says it.
    function since() as String {
        var tenths = Dev.tenthsOfHours();
        return "Running " + (tenths / 10) + "." + (tenths % 10) + " h";
    }

}


class DevMenuDelegate extends SettingsMenuDelegate {

    private var _menu as DevMenu;
    private var _changed as Method() as Void;

    function initialize(menu as DevMenu, changed as Method() as Void) {
        SettingsMenuDelegate.initialize(menu, changed);
        _menu = menu;
        _changed = changed;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (DevMenu.EDITION.equals(id)) {
            Properties.setValue(Edition.DEV_PREMIUM, !Edition.isPremium());
            _changed.invoke();
        } else if (DevMenu.MEASUREMENTS.equals(id)) {
            var view = new DevScreens();
            WatchUi.pushView(view, new DevScreensDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (DevMenu.RESET.equals(id)) {
            WatchUi.pushView(new WatchUi.Confirmation("Reset the measurements?"),
                new DevResetDelegate(_menu), WatchUi.SLIDE_LEFT);
        } else {
            SettingsMenuDelegate.onSelect(item);
        }
    }

}


class DevResetDelegate extends WatchUi.ConfirmationDelegate {

    private var _menu as DevMenu;

    function initialize(menu as DevMenu) {
        ConfirmationDelegate.initialize();
        _menu = menu;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            Dev.reset();
            _menu.refresh();
        }
        return true;
    }

}
