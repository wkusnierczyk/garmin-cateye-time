using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


// The development build's application, its manifest's entry (manifest-dev.xml): the store
// builds' App, with the timed face (DevFace) for its view, and for its settings the face's menu
// with the build's own rows after it (DevMenu). Extending App rather than replacing its members
// under annotations leaves App, and so the store builds, untouched.
class DevApp extends App {

    private var _face as DevFace? = null;
    // Weak, so that the menu's memory goes once it is closed.
    private var _menu as WeakReference? = null;

    function initialize() {
        App.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        App.onStart(state);
        Dev.start();
    }

    function onStop(state as Dictionary?) as Void {
        Dev.stop();
        App.onStop(state);
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var face = new DevFace();
        _face = face;
        return [ face ];
    }

    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var menu = new DevMenu();
        _menu = menu.weak();
        return [ menu, new DevMenuDelegate(menu, method(:onSettingsChanged)) ];
    }

    // As App's, for this build's face and menu; the edition switch is one of the settings.
    function onSettingsChanged() as Void {
        Dev.changed();
        var menu = _menu;
        if (menu != null && menu.stillAlive()) {
            (menu.get() as DevMenu).refresh();
        }
        var face = _face;
        if (face != null) {
            face.settingsChanged();
        }
        WatchUi.requestUpdate();
    }

}
