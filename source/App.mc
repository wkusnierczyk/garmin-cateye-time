using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


class App extends Application.AppBase {

    private var _face as Face? = null;
    // Weak, so that the menu's memory goes once it is closed.
    private var _menu as WeakReference? = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var face = new Face();
        _face = face;
        return [ face ];
    }

    // Every setting can be changed on the watch too, in every edition.
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var menu = new SettingsMenu();
        _menu = menu.weak();
        return [ menu, new SettingsMenuDelegate(menu, method(:onSettingsChanged)) ];
    }

    // Called by the system for a change on the phone, and by the menu for one on the watch.
    function onSettingsChanged() as Void {
        var menu = _menu;
        if (menu != null && menu.stillAlive()) {
            (menu.get() as SettingsMenu).refresh();
        }
        var face = _face;
        if (face != null) {
            face.settingsChanged();
        }
        WatchUi.requestUpdate();
    }

}
