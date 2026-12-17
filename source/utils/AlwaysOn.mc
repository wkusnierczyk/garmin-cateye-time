import Toybox.Lang;


// The always-on scene's mask (design/DESIGN.md §10): a black checkerboard over what is drawn,
// which swaps its black and clear pixels every minute, so that no pixel is lit for longer than
// a minute and half of what is drawn is lit at any time.
module AlwaysOn {

    // Where the mask's cell starts, along x, for it to cover a cell that starts at (x, y): x or
    // the pixel after it, whichever makes the mask's black pixels those of this minute. They are
    // told by their place on the screen, so two masks that overlap agree.
    function start(x as Number, y as Number, minute as Number) as Number {
        // & 1 rather than % 2, which is -1 for an odd number below 0.
        return x + ((x + y + minute) & 1);
    }

}
