#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
source "$ROOT/scripts/probe-lib.sh"
if [[ "${1:-}" != "--private-bus" ]]; then
    _probe_private_bus "$0" "$@"
fi
shift
_probe_require_qs

# the trap goes first: a failed mktemp below would otherwise leave the
# directory already made behind
probe_root=""
probe_pid=""
cleanup() {
    _probe_stop "$probe_pid"
    [ -z "$probe_root" ] || rm -rf "$probe_root"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

probe_root="$(mktemp -d "${TMPDIR:-/tmp}/galene-wallpaper.XXXXXX")"
mkdir -p "$probe_root/config/galene" "$probe_root/runtime" "$probe_root/project" "$probe_root/bin"
chmod 0700 "$probe_root/runtime"
_probe_project "$ROOT" scripts/probe-wallpaper-apply.qml "$probe_root/project"

# stands in for wallpaper-set: the probe steers it by the path it picks
cat > "$probe_root/bin/wallpaper-stub" <<EOF2
#!/usr/bin/env bash
case "\$1" in *slow*) sleep 1 ;; esac
printf 'done %s\\n' "\$1" >> "$probe_root/done"
case "\$1" in *bad*) echo "stub: refused \$1" >&2; exit 1 ;; esac
exit 0
EOF2
chmod +x "$probe_root/bin/wallpaper-stub"
# the checked-in defaults name no command, which leaves the picker unavailable
printf '{"__version":1,"wallpaperCommand":"%s","wallpaperLast":"/w/start.jpg"}\n' \
    "$probe_root/bin/wallpaper-stub" > "$probe_root/config/galene/settings.json"

GALENE_WALLPAPER_PROBE_ROOT="$probe_root" \
    XDG_CONFIG_HOME="$probe_root/config" XDG_STATE_HOME="$probe_root/config" XDG_CACHE_HOME="$probe_root/config/cache" \
    XDG_RUNTIME_DIR="$probe_root/runtime" HYPRLAND_INSTANCE_SIGNATURE="" NIRI_SOCKET="" \
    QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen \
    QT_NO_XDG_DESKTOP_PORTAL=1 setsid qs -p "$probe_root/project/probe-wallpaper-apply.qml" --no-color >"$probe_root/probe.log" 2>&1 &
probe_pid=$!
_probe_wait "$probe_root/probe.log" "$probe_pid" 'PROBE-WALLPAPER' 160 0.25 || true

errs="$(_probe_errors "$probe_root/probe.log")"
if ! grep -q 'PROBE-WALLPAPER passed' "$probe_root/probe.log" \
        || grep -q 'PROBE-FAIL' "$probe_root/probe.log" || [ -n "$errs" ]; then
    cat "$probe_root/probe.log" >&2
    echo 'FAIL: wallpaper apply probe failed or logged a runtime error' >&2
    exit 1
fi
# the restore is the one decision this area logs; a probe that passed without it ran nothing
if [ "$(grep -c 'selection restored to' "$probe_root/probe.log" || true)" != 2 ]; then
    cat "$probe_root/probe.log" >&2
    echo 'FAIL: expected two logged restores (the plain failure and the queued one)' >&2
    exit 1
fi
grep -oE 'PROBE-WALLPAPER passed [0-9]+ checks' "$probe_root/probe.log" | tail -1
