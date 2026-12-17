using Toybox.Application;
using Toybox.Test;

import Toybox.Lang;


// premium/source is on the sourcePath of premium.jungle and dev.jungle, and on no other, so this
// file is compiled into Premium and the development build alone. It is here to prove exactly
// that: that the directory compiles, and that it stays out of Lite, where it would run in the
// Lite suite and fail on Lite's name. It also keeps the directory there until a Premium feature
// puts code in it.
(:test)
function premiumSourceStaysOutOfLite(logger as Test.Logger) as Boolean {
    var name = Application.loadResource(Rez.Strings.AppName) as String;
    Test.assertMessage(name.equals("Catpaw Time Premium") || name.equals("Catpaw Time Dev"),
        "premium/source is compiled only into Premium and the development build, not into Lite, "
            + "which is named Catpaw Time");
    return true;
}
