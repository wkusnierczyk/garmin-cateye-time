using Toybox.Application;
using Toybox.Test;

import Toybox.Lang;


// premium/source is on premium.jungle's sourcePath and on no other, so this file is compiled
// into the Premium build alone. It is here to prove exactly that: that the directory compiles,
// and that it stays out of Lite, where it would run in the Lite suite and fail on Lite's name.
// It also keeps the directory there until a Premium feature puts code in it.
(:test)
function premiumSourceStaysOutOfLite(logger as Test.Logger) as Boolean {
    Test.assertEqualMessage(
        Application.loadResource(Rez.Strings.AppName), "Catpaw Time Premium",
        "premium/source is compiled only into Premium, which is named Catpaw Time Premium");
    return true;
}
