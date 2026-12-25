import Toybox.Lang;


// One setting: its property, its name, the names of its values, and the index of its default.
// An on/off setting has the two values Off and On, 0 and 1, and is stored as a boolean.
class Option {

    var key as String;
    var name as ResourceId;
    var values as Array<ResourceId>;
    var fallback as Number;
    var isSwitch as Boolean;

    function initialize(
        key_ as String, name_ as ResourceId, values_ as Array<ResourceId>?, fallback_ as Number
    ) {
        key = key_;
        name = name_;
        isSwitch = values_ == null;
        values = values_ != null ? values_ : [Rez.Strings.Off, Rez.Strings.On] as Array<ResourceId>;
        fallback = fallback_;
    }

    // The index of the value now stored, or of the default if what is stored is not one.
    function read() as Number {
        if (isSwitch) {
            return PropertyUtils.getBoolean(key, fallback == 1) ? 1 : 0;
        }
        return PropertyUtils.getChoice(key, fallback, values.size());
    }

    // The index of the value after another, round to the first.
    function after(index as Number) as Number {
        return (index + 1) % values.size();
    }

}


// The face's settings (design/DESIGN.md §11), in the order of the watch's menu and of the
// phone's screen, resources/settings/settings.xml. What each value means to the face is in
// Settings. tools/check-settings.py holds the three and the properties together.
module Options {

    // The names of Settings.PALETTE's colours.
    function colours() as Array<ResourceId> {
        return [
            Rez.Strings.ColourCream, Rez.Strings.ColourRed, Rez.Strings.ColourCoral,
            Rez.Strings.ColourAmber, Rez.Strings.ColourRose, Rez.Strings.ColourPink,
            Rez.Strings.ColourMint, Rez.Strings.ColourSky
        ] as Array<ResourceId>;
    }

    function all() as Array<Option> {
        return [
            new Option("secondsPaws", Rez.Strings.SettingSecondsPaws, null, 1),
            new Option("trailLength", Rez.Strings.SettingTrailLength, [
                Rez.Strings.Seconds15, Rez.Strings.Seconds30, Rez.Strings.Seconds45,
                Rez.Strings.Seconds60
            ] as Array<ResourceId>, 3),
            new Option("timeColour", Rez.Strings.SettingTimeColour, [
                Rez.Strings.TimeEyes, Rez.Strings.TimeGrey
            ] as Array<ResourceId>, 0),
            new Option("time", Rez.Strings.SettingTime, null, 1),
            new Option("trailColour", Rez.Strings.SettingTrailColour, colours(), 0),
            new Option("leaderColour", Rez.Strings.SettingLeaderColour,
                ([Rez.Strings.LeaderTrail] as Array<ResourceId>).addAll(colours()), 0),
            new Option("irisColour", Rez.Strings.SettingIrisColour, [
                Rez.Strings.IrisAmber, Rez.Strings.IrisGreen, Rez.Strings.IrisBlue,
                Rez.Strings.IrisRedRainbow, Rez.Strings.IrisVioletRainbow, Rez.Strings.IrisSplit,
                Rez.Strings.IrisAdaptive, Rez.Strings.IrisChanging
            ] as Array<ResourceId>, 1),
            new Option("intensity", Rez.Strings.SettingIntensity, [
                Rez.Strings.IntensitySoft, Rez.Strings.IntensitySaturated
            ] as Array<ResourceId>, 0),
            new Option("eyeOpenness", Rez.Strings.SettingEyeOpenness, [
                Rez.Strings.EyesSleepy, Rez.Strings.EyesRelaxed, Rez.Strings.EyesAlert,
                Rez.Strings.EyesWide
            ] as Array<ResourceId>, 3),
            new Option("pupil", Rez.Strings.SettingPupil, [
                Rez.Strings.PupilSlit, Rez.Strings.PupilNarrow, Rez.Strings.PupilMedium,
                Rez.Strings.PupilWide
            ] as Array<ResourceId>, 2),
            new Option("lapBlink", Rez.Strings.SettingLapBlink, [
                Rez.Strings.BlinkHalf, Rez.Strings.BlinkFull, Rez.Strings.BlinkOff
            ] as Array<ResourceId>, 0),
            new Option("casualBlink", Rez.Strings.SettingCasualBlink, [
                Rez.Strings.BlinkOff, Rez.Strings.Every3, Rez.Strings.Every6, Rez.Strings.Every10,
                Rez.Strings.Every20, Rez.Strings.Every30
            ] as Array<ResourceId>, 3),
            new Option("ticks", Rez.Strings.SettingTicks, null, 1),
            new Option("nose", Rez.Strings.SettingNose, null, 1),
            new Option("date", Rez.Strings.SettingDate, null, 1)
        ] as Array<Option>;
    }

}
