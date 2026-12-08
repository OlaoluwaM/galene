pragma Singleton

import QtQuick
import Quickshell
import "../services"

Singleton {
    id: root

    // exact family only: Qt 6 passes this verbatim, a comma list trips fontconfig 2.18's family guesser
    readonly property string defaultFont: "JetBrainsMono Nerd Font"
    readonly property string font: {
        // families is every installed family, not a Nerd-only slice: a chosen
        // font just has to exist. Icons draw in iconFont below, so the text
        // family needs no Nerd glyphs of its own.
        const installed = FontScan.families
        const chosen = ShellSettings.fontFamily
        // an empty scan means fc-list is absent or still running, not that the font is gone
        if (chosen.length > 0 && (installed.length === 0 || installed.indexOf(chosen) >= 0))
            return chosen
        // the default is not installed everywhere; without a Nerd Font the bar is all tofu
        if (installed.length === 0 || installed.indexOf(root.defaultFont) >= 0) return root.defaultFont
        // last resort stays a Nerd face: without the symbols face it is the text font that draws the icons
        return FontScan.nerdFamilies.length > 0 ? FontScan.nerdFamilies[0] : installed[0]
    }
    // icons draw in a face of their own: left to glyph fallback, the face that covers them
    // follows the text family, and their size and spacing move with every font change
    readonly property string defaultIconFont: "Symbols Nerd Font"
    readonly property string wantedIconFont: ShellSettings.iconFontFamily.trim().length > 0
        ? ShellSettings.iconFontFamily.trim() : root.defaultIconFont
    // until the scan has found that face the text font draws the icons, by its own Nerd
    // glyphs or by glyph fallback: asking for a face that is not installed would hand the
    // choice to fontconfig's default
    readonly property string iconFont: FontScan.families.indexOf(root.wantedIconFont) >= 0
        ? root.wantedIconFont : root.font
    readonly property bool iconFontMissing: FontScan.scanned && iconFont !== wantedIconFont
    onIconFontMissingChanged: if (iconFontMissing)
        console.info(ShellSettings.log, "galene: icon face", wantedIconFont, "is not installed, icons draw in the text font", iconFont)
    // normalize on xHeight, not line height (the Meslo LG variants differ only in line gap); 0.55 = JetBrainsMono, so the default scales at 1.0
    readonly property real fontScale: Math.max(0.85, Math.min(1.2, 0.55 / Math.max(0.3, _fm.xHeight / 100)))
    readonly property int fontSize: Math.round(12 * ShellSettings.uiScale * fontScale)
    readonly property int iconSize: Math.round(12 * ShellSettings.uiScale)
    // barIconSize's scaled value, derived once: the image-icon widgets (tray, workspace
    // app icons) size from the setting, while glyph ink stays on iconSize above
    readonly property int barIconSize: Math.round(ShellSettings.barIconSize * ShellSettings.uiScale)

    FontMetrics { id: _fm; font.family: root.font; font.pixelSize: 100 }
    // the icon face's ascent as a fraction of its px size, for ShellIcon's line box
    readonly property real iconAscent: _iconFm.ascent / 100
    FontMetrics { id: _iconFm; font.family: root.iconFont; font.pixelSize: 100 }
    // how far above the baseline the text face's digits centre, as a fraction of the px
    // size. A line's centre is not its ink's: where the digits land inside the line turns
    // on the face and on how its metrics round at a size, up to a pixel. Text that shares a
    // centre line with an icon is placed by this instead, through ShellText.inkCentre.
    // Read at 1000px: ink bounds come back in whole pixels, too coarse at 100
    readonly property real digitCentre: -(_digitM.tightBoundingRect.y + _digitM.tightBoundingRect.height / 2) / 1000
    TextMetrics { id: _digitM; font.family: root.font; font.pixelSize: 1000; text: "0123456789" }

    readonly property int capHeight: Math.ceil(_capM.height)
    TextMetrics { id: _capM; font.family: root.font; font.pixelSize: root.fontSize; text: "M" }

    // the same size at uiScale 1.0; a surface fixed in px widens by what the type gained over it
    readonly property int fontSizeBase: Math.round(12 * root.fontScale)

    // the same measure at uiScale 1.0; row metrics grow past their design height only above it
    readonly property int capHeightBase: Math.ceil(_capBaseM.height)
    TextMetrics { id: _capBaseM; font.family: root.font; font.pixelSize: root.fontSizeBase; text: "M" }

    // small type steps floor so a lowered uiScale cannot push secondary text under legibility; sizes above body need no floor
    readonly property int fontLabel:   Math.max(9, fontSize - 1)
    readonly property int fontCaption: Math.max(9, fontSize - 2)
    readonly property int fontMicro:   Math.max(8, fontSize - 3)
    readonly property int fontTiny:    Math.max(8, fontSize - 4)

    readonly property int hPad: 14

    // the packaged command is a shell string like the other packaging-only *Command settings, so a
    // bare script path and a path with arguments both run; empty leaves the tool-based fallback
    readonly property list<string> lockCommand: ShellSettings.lockCommand.trim().length > 0
        ? ["sh", "-c", ShellSettings.lockCommand]
        : SystemTools.hasHyprlock ? ["hyprlock"]
        : SystemTools.hasLoginctl ? ["loginctl", "lock-session"] : []
    readonly property list<string> suspendCommand: SystemTools.hasSystemctl ? ["systemctl", "suspend"]
        : SystemTools.hasLoginctl ? ["loginctl", "suspend"] : []
    readonly property list<string> rebootCommand: root._closingAppsFirst("reboot",
        SystemTools.hasSystemctl ? ["systemctl", "reboot"]
        : SystemTools.hasLoginctl ? ["loginctl", "reboot"] : [])
    readonly property list<string> poweroffCommand: root._closingAppsFirst("poweroff",
        SystemTools.hasSystemctl ? ["systemctl", "poweroff"]
        : SystemTools.hasLoginctl ? ["loginctl", "poweroff"] : [])
    // on Hyprland the same script as Log out gives apps the chance to save first; an empty
    // command stays empty so the row still reads as unavailable
    function _closingAppsFirst(action: string, command): var {
        if (command.length === 0 || !Compositor.isHyprland || !SystemTools.hasHyprctl) return command
        return HyprDispatch.sessionEndCommand(action, command)
    }
    // the compositor's own exit ends the session the way its quit keybind would
    readonly property list<string> logoutCommand: {
        if (Compositor.isHyprland && SystemTools.hasHyprctl) return HyprDispatch.exitCommand()
        if (Compositor.isNiri) return ["niri", "msg", "action", "quit", "--skip-confirmation"]
        const session = String(Quickshell.env("XDG_SESSION_ID") || "")
        return SystemTools.hasLoginctl && session.length > 0 ? ["loginctl", "terminate-session", session] : []
    }
}
