import QtQuick
import "../../config"

// A Nerd Font icon. It draws in Settings.iconFont, never the text font, so an icon keeps
// its shape, size and place whichever text font is chosen. A TextMetrics that measures an
// icon takes the same family.
ShellText {
    // A place that centres the glyph by itself, with no text line to sit in, asks for the
    // face's bare line. The symbols face centres each glyph's ink on that line's centre, so
    // centring the line centres the ink and nothing has to be measured. Only that face
    // promises it: a text font standing in for it, or another icon face, is centred by a
    // line of its own, and its ink can sit up to a pixel off.
    property bool bareLine: false

    // A glyph slot is sometimes handed ordinary characters: a settings row previews the
    // bar's separator or workspace marker in its lead cell. Those are text, drawn like the
    // bar draws them, so only a private-use codepoint takes the icon face. An empty slot
    // counts as an icon and keeps its line.
    readonly property int _lead: text.length > 0 ? text.codePointAt(0) : 0xF0000
    readonly property bool _isIcon: (_lead >= 0xE000 && _lead <= 0xF8FF) || _lead >= 0xF0000
    font.family: _isIcon ? Settings.iconFont : Settings.font

    // The symbols face lays a glyph in a bare em square. An icon that sits among text is
    // placed by its line box, and those placements were tuned in a text line: 1.2em tall
    // with its baseline at 0.956em, the line glyph fallback lent an icon from the mono face
    // around it. There the icon keeps a line of that shape, held as constants so that no
    // text font can move it; centred to whole pixels in the bare square, an icon at an odd
    // px size sits up to a pixel higher. A text font standing in for a missing icon face
    // brings a text line of its own and is left alone, and the padding never shrinks a face
    // whose own line is already taller.
    readonly property bool _ownFace: _isIcon && Settings.iconFont !== Settings.font
    readonly property bool _textLine: _ownFace && !bareLine
    topPadding: _textLine ? Math.max(0, (0.956 - Settings.iconAscent) * font.pixelSize) : 0
    // px * 6 / 5 stays exact where 1.2 * px can land a hair past a whole number
    bottomPadding: _textLine ? Math.max(0, Math.ceil(font.pixelSize * 6 / 5) - topPadding - contentHeight) : 0
}
