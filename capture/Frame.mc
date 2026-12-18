import Toybox.Lang;

// The moment one capture build shows (#17). tools/make-graphics.py writes a copy of this file for
// each frame it captures, over a copy of the tree, and never into the repository; this one is for
// building the capture by hand:
//
//   monkeyc -f "monkey.jungle;graphics.jungle;lite.jungle" ...
module Frame {

    // Wall-clock seconds since 1970-01-01 00:00, as if UTC: 2026-12-18 10:08:42.
    const MOMENT = 1797588522;

    // Draw the always-on scene.
    const ALWAYS_ON = false;

}
