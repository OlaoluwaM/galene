pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "config"
import "services"
import "modules/common"
import "modules/menu/controls"

// A pill's glyph and text hold their place: the glyph sits on the pill's centre line and
// stays there when the text shows, and the text's digits centre on that line too, as the
// clock's do. Checked at even and odd pill heights and across the interface scale, which
// walks the glyph and line heights through odd and even values. Real Pills in a real
// offscreen window, since a Row only lays out inside a window's polish loop. The digits'
// ink is read here from the face's outlines, not through ShellText.inkCentre, so a slip in
// the figure the shell places text by fails as a slip in the placing does. It reads the
// outlines the shell reads, at the regular weight, and never the drawn pixels.
// This checks where the glyph's line sits, not its ink: the ink follows the line only in
// the icon face's bare line, so the probe also holds the pill to that line. The padding
// half of that check has teeth only where the icon face is installed; without it the
// text font draws the icons and no line is padded. The summary line names the face the
// icons were measured in. The media card's skip buttons centre a glyph the same way and
// are held to the same line.
ShellRoot {
    id: root

    property int checks: 0
    property int failures: 0
    property int phase: 0
    readonly property var scales: [1.0, 0.85, 1.15]
    // reference glyph and fill, as the bar's widgets declare them: sizes from small to large
    readonly property var specs: [["\u{F0928}", 0.54], ["\u{F0079}", 0.72], ["\u{F0EE0}", 0.57],
        ["\u{F057E}", 0.43], ["\u{F044A}", 0.78]]
    readonly property string label: "100%"
    // the icon face arrives with the font scan, and on the cold font cache a test run
    // starts from the scan outlasts the first ticks: measured before it lands, every
    // glyph would still be in the text font
    readonly property bool facesKnown: SystemTools.ready && !FontScan.scanning
        && (FontScan.scanned || !SystemTools.hasFcList || FontScan.lastError.length > 0)

    function check(ok: bool, label: string): void {
        root.checks++
        if (ok) return
        root.failures++
        console.warn("PROBE-FAIL " + label)
    }

    function find(item: Item, text: string): Item {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.text === text && child.baselineOffset !== undefined) return child
            const deeper = root.find(child, text)
            if (deeper) return deeper
        }
        return null
    }

    // where a text item's digits centre inside an ancestor. The ink is read large and
    // scaled down: at the drawn size its bounds come back in whole pixels, a third of a
    // pixel out at 10px, while the distance-field glyphs themselves scale exactly
    function digitInk(text: Item, within: Item): real {
        const ink = _digits.tightBoundingRect
        return text.mapToItem(within, 0, 0).y + text.baselineOffset
            + (ink.y + ink.height / 2) * text.font.pixelSize / _digits.font.pixelSize
    }
    // a text line centred as a box misses by up to a pixel
    readonly property real inkSlack: 0.02

    TextMetrics { id: _digits; font.family: Settings.font; font.pixelSize: 1000; text: "0123456789" }

    function measure(): void {
        const at = "scale " + ShellSettings.uiScale + " font " + Settings.fontSize + "px"
        for (let i = 0; i < pills.count; i += 2) {
            const bare = pills.itemAt(i), full = pills.itemAt(i + 1)
            const where = at + " glyph " + bare.spec[0].codePointAt(0).toString(16) + " pill " + bare.height + "px"
            const bareGlyph = root.find(bare, bare.spec[0]), fullGlyph = root.find(full, full.spec[0])
            const text = root.find(full, root.label)
            root.check(!!bareGlyph && !!fullGlyph && !!text, where + ": the glyph and text are laid out")
            if (!bareGlyph || !fullGlyph || !text) continue
            root.check(bareGlyph.bareLine && bareGlyph.topPadding === 0 && bareGlyph.bottomPadding === 0,
                where + ": the glyph takes the icon face's bare line")
            const bareY = bareGlyph.mapToItem(bare, 0, 0).y, fullY = fullGlyph.mapToItem(full, 0, 0).y
            root.check(bareY === fullY, where + ": the glyph holds its place when the text shows ("
                + bareY + " bare, " + fullY + " with text)")
            // an odd pill has no whole-pixel centre; the row takes the lower pixel there
            const centre = Math.ceil(bare.height / 2)
            root.check(bareY + bareGlyph.height / 2 === centre, where + ": the glyph's line centres on the pill ("
                + (bareY + bareGlyph.height / 2) + ", centre " + centre + ")")
            const textInk = root.digitInk(text, full)
            root.check(Math.abs(textInk - centre) < root.inkSlack, where + ": the text's digits centre on the pill ("
                + textInk + ", centre " + centre + ")")
        }
        for (const clock of [evenClock, oddClock]) {
            const where = at + " clock in a " + clock.parent.height + "px row"
            const digits = root.find(clock, root.label)
            root.check(!!digits, where + ": the digits are laid out")
            if (!digits) continue
            const ink = root.digitInk(digits, clock.parent), centre = Math.ceil(clock.parent.height / 2)
            root.check(Math.abs(ink - centre) < root.inkSlack, where + ": the digits centre on the row ("
                + ink + ", centre " + centre + ")")
        }
        for (const button of [skip, skipOddOut]) {
            const where = at + " skip button glyph " + button.glyphPixelSize + "px"
            const glyph = root.find(button, button.glyph)
            root.check(!!glyph, where + ": the glyph is laid out")
            if (!glyph) continue
            root.check(glyph.bareLine && glyph.topPadding === 0 && glyph.bottomPadding === 0,
                where + ": the glyph takes the icon face's bare line")
            const centre = glyph.mapToItem(button, 0, 0).y + glyph.height / 2
            root.check(centre === button.height / 2, where + ": the glyph's line centres on the button ("
                + centre + ", centre " + button.height / 2 + ")")
        }
    }

    FloatingWindow {
        visible: true
        implicitWidth: 400
        implicitHeight: 1200

        Column {
            Repeater {
                id: pills
                model: root.specs.length * 4

                Pill {
                    required property int index
                    readonly property var spec: root.specs[Math.floor(index / 4)]
                    readonly property int extra: index % 4 >= 2 ? 1 : 0
                    height: Metrics.barRowHeight + extra
                    glyph: spec[0]
                    glyphSizeReference: spec[0]
                    glyphFill: spec[1]
                    text: index % 2 === 1 ? root.label : ""
                }
            }
            // two sizes a pixel apart, so one of them is odd at every scale: the odd glyph
            // centres on a half pixel, which a rounded y would miss
            Item {
                width: 80
                height: 44
                MediaButton { id: skip; glyph: "\u{F04AE}" }
            }
            Item {
                width: 80
                height: 44
                MediaButton { id: skipOddOut; glyph: "\u{F04AE}"; glyphPixelSize: skip.glyphPixelSize - 1 }
            }
            Item {
                width: 80
                height: Metrics.barRowHeight
                RollingText { id: evenClock; text: root.label; animate: false }
            }
            Item {
                width: 80
                height: Metrics.barRowHeight + 1
                RollingText { id: oddClock; text: root.label; animate: false }
            }
        }
    }

    Timer {
        // long enough for a scale change to reach the metrics and the row to lay out again
        interval: 400
        running: true
        repeat: true
        onTriggered: {
            if (!root.facesKnown) return
            if (root.phase > 0) root.measure()
            if (root.phase < root.scales.length) {
                ShellSettings.uiScale = root.scales[root.phase]
                root.phase++
                return
            }
            console.log("PROBE-PILL-ALIGNMENT " + (root.failures ? "failed" : "passed")
                + " " + root.checks + " checks, icons in " + Settings.iconFont)
            console.log("PROBE-PILL-ALIGNMENT-DONE")
            stop()
        }
    }
}
