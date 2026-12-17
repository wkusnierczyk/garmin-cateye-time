using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.Test;

import Toybox.Lang;


// The edition exclusions, guarded from the one resource the builds are known to disagree on: the
// application name; and Edition.isPremium, in each build.
//
// Each build excludes the others' annotations by appending them to monkey.jungle's exclusion
// list -- lite.jungle appends (:premium) and (:dev), premium.jungle (:lite) and (:dev), and
// dev.jungle (:lite), (:premium) and (:store). A jungle layered after the edition jungle that
// replaced the list instead would drop those exclusions without a word, and Lite would carry
// Premium's code or the development build's, or the reverse. So each test below is annotated
// with one build and asserts that build's name: compiled into another build's suite, it fails
// there. No exclusion can be dropped quietly; tools/check-dev-leak.py checks the lists as well.
//
// Unit tests are stripped from a release build, so this file leaves the Lite release PRG
// byte for byte what it was ("make check-lite").
(:test :lite)
function liteDeclarationsStayOutOfPremium(logger as Test.Logger) as Boolean {
    Test.assertEqualMessage(
        Application.loadResource(Rez.Strings.AppName), "Catpaw Time",
        "a (:lite) declaration is compiled only into Lite, which is named Catpaw Time");
    Test.assertMessage(!Edition.isPremium(), "Lite is not Premium");
    return true;
}


(:test :premium)
function premiumDeclarationsStayOutOfLite(logger as Test.Logger) as Boolean {
    Test.assertEqualMessage(
        Application.loadResource(Rez.Strings.AppName), "Catpaw Time Premium",
        "a (:premium) declaration is compiled only into Premium, which is named Catpaw Time Premium");
    Test.assertMessage(Edition.isPremium(), "Premium is Premium");
    return true;
}


(:test :dev)
function devDeclarationsStayOutOfTheStoreBuilds(logger as Test.Logger) as Boolean {
    Test.assertEqualMessage(
        Application.loadResource(Rez.Strings.AppName), "Catpaw Time Dev",
        "a (:dev) declaration is compiled only into the development build, which is named Catpaw Time Dev");
    return true;
}


// The development build's switch is the devPremium property, and anything but true is Lite.
(:test :dev)
function theDevelopmentBuildIsTheEditionItsSwitchSays(logger as Test.Logger) as Boolean {
    var was = Properties.getValue(Edition.DEV_PREMIUM);
    try {
        Properties.setValue(Edition.DEV_PREMIUM, true);
        Test.assertMessage(Edition.isPremium(), "the switch on is Premium");
        Properties.setValue(Edition.DEV_PREMIUM, false);
        Test.assertMessage(!Edition.isPremium(), "the switch off is Lite");
    } finally {
        Properties.setValue(Edition.DEV_PREMIUM, was != null ? was : false);
    }
    return true;
}
