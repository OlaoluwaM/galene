import QtQuick
import "../../config"

// Shell-wide text defaults. QtRendering, not NativeRendering: the outputs run at scale
// 1.25 but Qt reports dpr 2, so the compositor already resamples every buffer by 0.625 and
// there is no device pixel grid left to snap to. Distance-field glyphs also survive the
// hover and press scales that wrap most button labels, which a rasterised glyph cannot.
Text {
    font.family: Settings.font
    renderType: Text.QtRendering
    textFormat: Text.PlainText

    // The y that sets the digits' ink on the centre line of a box h tall. Text that shares a
    // centre line with an icon is placed by it (y: inkY(parent.height)), so the two meet
    // whatever the text face's line does at that size. The centre is the whole pixel an
    // anchor takes, so the box may be odd or even and still be centred by an anchor itself;
    // the y under it stays unrounded, as a bare-line icon's does. It holds for the text face
    // only.
    function inkY(h: real): real {
        return Math.round(h / 2) - baselineOffset + Settings.digitCentre * font.pixelSize
    }
}
