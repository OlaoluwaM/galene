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

    // Where the digits' ink centres, down from the item's top. Text that shares a centre
    // line with an icon is placed by it (y: parent.height / 2 - inkCentre), unrounded as a
    // bare-line icon is, so the two meet whatever the text face's line does at that size.
    // It holds for the text face only.
    readonly property real inkCentre: baselineOffset - Settings.digitCentre * font.pixelSize
}
