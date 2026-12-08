pragma Singleton

import QtQuick
import Quickshell
import "../services"

Singleton {
    id: root

    // an arm-then-confirm row must reject the second half of a double-click; not a Motion
    // token because every one of those returns 0 under reduce motion, which would re-arm the trap
    readonly property int confirmGuardMs: 400

    function widgetGapFor(compact: bool): int {
        return compact ? Math.max(3, Math.round(ShellSettings.barSpacing * 0.5))
                       : ShellSettings.barSpacing
    }

    // the divider owns the whole span between two widgets, not gap + mark + gap
    function dividerSpanFor(compact: bool): int {
        const gap = widgetGapFor(compact)
        return compact ? Math.max(9, gap + 4)
                       : Math.max(14, gap + 6)
    }

    function titleGapFor(compact: bool): int {
        return Math.max(compact ? 6 : 9, widgetGapFor(compact))
    }

    function pillPadFor(compact: bool): int { return compact ? 2 : 5 }
    function pillGapFor(compact: bool): int { return compact ? 3 : 5 }

    // hover surfaces borrow the bar's own corner rounding; a capsule inside a gently rounded bar reads as a foreign shape
    function hoverRadiusFor(size: real): real {
        return Math.max(3, Math.min(size / 2, ShellSettings.barRadius))
    }

    function clockDateGapFor(compact: bool): int { return compact ? 4 : 8 }

    // a proportional cap alone lets one client own an ultrawide bar
    function windowTitleWidthFor(compact: bool): int { return compact ? 280 : 420 }

    // about sixty-five monospace characters: enough to reveal a clipped title without spanning the screen
    function barHintWidthFor(available: real): real {
        return Math.min(available, Math.round(Settings.fontCaption * 40))
    }

    // 4px multiples land on whole physical px at 1.25/1.5/1.75/2, not at 1.6; grows only with the font
    function rowHeightFor(design: real): int {
        return 4 * Math.ceil((design
            + Math.max(0, Settings.capHeight - Settings.capHeightBase)) / 4)
    }

    // same grid, for edges rather than rows: a span off the 4px grid puts its two borders on
    // opposite sub-pixel phases, and the one that lands on a half output px rasterizes twice as wide
    function snap4(v: real): int     { return 4 * Math.round(v / 4) }
    function snap4Up(v: real): int   { return 4 * Math.ceil(v / 4) }
    function snap4Down(v: real): int { return 4 * Math.floor(v / 4) }

    // a box that something centres in: an even height centres on a whole pixel, where an odd
    // one's centre is rounded, and which way it goes turns on what else sits beside it
    function evenHeight(h: real): int { return Math.ceil(h / 2) * 2 }

    // fixed icon cell: Nerd glyph ink spans 0.64-1.08x the px size, so a natural-width slot shoves the row on every glyph swap
    function iconCellFor(pixelSize: int): int { return Math.ceil(pixelSize * 1.1) }

    // bar glyphs size to one keyline: each reference glyph's longer ink side lands on this,
    // so a wide wifi fan and a tall bluetooth rune fill the same square; 10.5 keeps the bar
    // near the overall size its old hand-set 12-14px glyphs gave it
    readonly property real glyphKeyline: 10.5 * ShellSettings.uiScale
    // the media card's transport row: its buttons frame each glyph, so it sits smaller
    // than the bar's bare glyphs
    readonly property real mediaGlyphKeyline: 8.5 * ShellSettings.uiScale
    // one slot for every keyline-sized glyph, so every glyph box beside a divider is the same
    // width (the ink inside still sits where each glyph's advance puts it)
    readonly property int glyphCell: Math.ceil(glyphKeyline * 1.4)

    // inkW and inkH are the reference glyph's ink box as fractions of its px size. fill is the
    // ink's share of that box (0.55 is neutral): at one keyline a solid battery reads heavier
    // than an outline rune, so solid shapes come down and thin ones go up, gently
    function glyphSizeFor(inkW: real, inkH: real, fill: real): int {
        return glyphSizeAt(glyphKeyline, inkW, inkH, fill)
    }
    // the same rule against another surface's keyline (the media card's transport row)
    function glyphSizeAt(keyline: real, inkW: real, inkH: real, fill: real): int {
        const side = Math.max(inkW, inkH)
        if (side <= 0 || keyline <= 0) return Settings.iconSize + 2
        return Math.max(1, Math.round(keyline / side * Math.pow(Math.max(0.05, fill) / 0.55, -0.25)))
    }

    // the bar's glyph sizing lives here and in Pill, which has no singleton of its own to
    // hold a category. QML categories default to Debug; the size lines stay at Debug.
    readonly property LoggingCategory log: LoggingCategory {
        name: "galene.bar"
        defaultLogLevel: LoggingCategory.Info
    }

    // one height for every bar capsule, focus ring and workspace cell, on the menu rows' grid
    readonly property int barRowHeight: rowHeightFor(24)

    // how far the bar surface sits from the screen edge; every surface that hugs the bar derives from this,
    // so bar geometry has one definition instead of a copy per popup
    readonly property int barEdgeInset: ShellSettings.barFloating ? ShellSettings.barGap : 0
    readonly property bool barAtBottom: ShellSettings.barPosition === "bottom"

    // one side gap keeps bars and surfaces that align to them on the same grid. An
    // asymmetric compositor gap uses its normalized horizontal value from Compositor.
    function barSideGap(screenWidth: real): real {
        if (!ShellSettings.barFloating) return 0
        if (ShellSettings.barFitGaps && Compositor.windowGapX >= 0)
            return root.snap4(Compositor.windowGapX)
        return root.snap4(screenWidth * (1.0 - ShellSettings.barWidth) / 2)
    }

    function popupClearance(extraGap: real): real {
        return root.barEdgeInset + ShellSettings.barHeight + Math.max(0, extraGap)
    }

    // nothing to clear on a screen with the bar off; a null screen is still settling, so it keeps the full clearance
    function barPresent(screen): bool {
        return !screen || Monitors.barEnabled(screen)
    }

    function popupClearanceOn(screen, extraGap: real): real {
        return root.barPresent(screen) ? root.popupClearance(extraGap) : Math.max(6, extraGap)
    }

    // takes the clearance, not the gap: a surface that animates its own inset must pass the live value
    function popupY(windowHeight: real, popupHeight: real, atBottom: bool, edge: real): real {
        return Math.round(atBottom ? windowHeight - edge - popupHeight : edge)
    }

    // the middle of a bar is the span left free by its side zones, not the bar's own centre:
    // an uneven pair of sides otherwise pulls a centred item underneath the wider one
    function centeredSpanX(axis: real, span: real, freeLeft: real, freeRight: real): int {
        return Math.round(Math.max(freeLeft, Math.min(axis - span / 2, freeRight - span)))
    }

    // size short titles to their text; longer titles marquee within this limit
    readonly property int mediaTrackWidth: 160
}
