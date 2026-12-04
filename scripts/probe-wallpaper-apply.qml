import QtQuick
import Quickshell
import Quickshell.Io
import "services"

// the stand-in wallpaper command on the settings' wallpaperCommand is the only command
// Wallpapers can reach: a path containing "bad" fails, one containing "slow" takes a
// second, and each run appends "done <path>" to the done file as it exits
ShellRoot {
    id: root

    readonly property string base: Quickshell.env("GALENE_WALLPAPER_PROBE_ROOT")

    property int step: 0
    property int waited: 0
    property int checks: 0
    property int failures: 0
    property bool done: false

    function check(ok: bool, label: string): void {
        root.checks++
        if (ok) return
        root.failures++
        console.warn("PROBE-FAIL " + label)
    }

    function finish(): void {
        if (root.done) return
        root.done = true
        _ticks.stop()
        console.log("PROBE-WALLPAPER " + (root.failures ? "failed " : "passed ") + root.checks + " checks")
    }

    // holds a step until its condition lands; a condition that never lands fails the run
    function ready(ok: bool, label: string, limit: int): bool {
        if (ok) {
            root.waited = 0
            return true
        }
        if (++root.waited > limit) {
            root.check(false, label)
            root.finish()
        }
        return false
    }

    // the stand-in writes its done line just before it exits, so a run counts as over only
    // once onExited has also cleared the path being applied
    function exited(count: int): bool {
        return root.finished().length === count && Wallpapers._applyingPath === ""
    }

    function finished(): var {
        _done.reload()
        return _done.text().split("\n").filter(l => l.length > 0)
    }

    FileView { id: _done; path: root.base + "/done"; printErrors: false; blockLoading: true }

    Timer {
        id: _ticks
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            switch (root.step) {
            case 0:
                if (!root.ready(ShellSettings.ready && Wallpapers.available, "settings never loaded", 50)) return
                root.check(ShellSettings.wallpaperLast === "/w/start.jpg", "the seeded selection did not load")
                Wallpapers.apply("/w/good.jpg")
                root.check(ShellSettings.wallpaperLast === "/w/good.jpg", "a pick was not selected before its command ran")
                root.step++
                return
            case 1:
                if (!root.ready(root.exited(1), "the first pick never finished", 50)) return
                root.check(ShellSettings.wallpaperLast === "/w/good.jpg", "a pick that succeeded lost its selection")
                Wallpapers.apply("/w/bad.jpg")
                root.step++
                return
            case 2:
                if (!root.ready(root.exited(2), "the failing pick never finished", 50)) return
                root.check(ShellSettings.wallpaperLast === "/w/good.jpg",
                           "a failed pick left " + ShellSettings.wallpaperLast + " selected")
                // a pick queued behind a failing one: the restore lands first, the queued
                // pick's own selection after it
                Wallpapers.apply("/w/slow-bad.jpg")
                Wallpapers.apply("/w/next.jpg")
                root.step++
                return
            case 3:
                if (!root.ready(root.exited(4), "the queued pick never finished", 80)) return
                root.check(root.finished()[2] === "done /w/slow-bad.jpg" && root.finished()[3] === "done /w/next.jpg",
                           "the queued picks ran out of order: " + root.finished().join(", "))
                root.check(ShellSettings.wallpaperLast === "/w/next.jpg",
                           "a pick queued behind a failure was not selected")
                // the selection changed by something else mid-run is newer than the failure
                Wallpapers.apply("/w/slow-bad-2.jpg")
                ShellSettings.wallpaperLast = "/w/elsewhere.jpg"
                root.step++
                return
            case 4:
                if (!root.ready(root.exited(5), "the last pick never finished", 80)) return
                root.check(ShellSettings.wallpaperLast === "/w/elsewhere.jpg",
                           "a failure overwrote a selection made while it ran")
                root.finish()
                return
            }
        }
    }
}
