# shellcheck shell=bash
# Shared by check.sh and CI: one module list, one import-root
# lookup, one version floor, instead of diverging copies. Quickshell
# packages may split service plugins even when the `qs` binary exists, so check
# actual QML import paths rather than assuming one distro layout.

# check.sh compares this floor against the installed Quickshell runtime.
# shellcheck disable=SC2034
GALENE_MIN_QUICKSHELL="0.3.1"

# Reads the version out of `qs --version`, e.g. "Quickshell 0.3.1 (revision ...)".
# Prints nothing when the binary is missing or the format is one we don't know.
_galene_quickshell_version() {
    command -v qs >/dev/null 2>&1 || return 1
    # Qt prints a locale warning ahead of the version on a terminal under LC_ALL=C, so match the line, not line one
    qs --version 2>&1 | sed -n '/^[[:space:]]*[Qq]uickshell[[:space:]]/{s/.*[Qq]uickshell[[:space:]]\+v\?\([0-9]\+\(\.[0-9]\+\)*\).*/\1/p;q;}'
}

# 0 when $1 is at least $2, comparing dot-separated numbers left to right.
_galene_version_at_least() {
    [ "$1" = "$2" ] && return 0
    [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)" = "$2" ]
}

# The array is consumed by the scripts that source this library; checking this
# file by itself cannot see those references.
# shellcheck disable=SC2034
GALENE_REQUIRED_QML_MODULES=(
    QtQuick
    QtQuick.Effects
    QtQuick.Shapes
    Quickshell
    Quickshell.Bluetooth
    Quickshell.Hyprland
    Quickshell.Io
    Quickshell.Networking
    Quickshell.Services.Mpris
    Quickshell.Services.Notifications
    Quickshell.Services.Pam
    Quickshell.Services.Pipewire
    Quickshell.Services.SystemTray
    Quickshell.Services.UPower
    Quickshell.Wayland
    Quickshell.Widgets
)

_galene_qml_import_roots=()
# Nix Qt wrappers use this variable for module roots. Keep it separate from
# QML2_IMPORT_PATH so a direct tool invocation sees the same modules as qs.
if [ -n "${NIXPKGS_QT6_QML_IMPORT_PATH:-}" ]; then
    IFS=: read -r -a _galene_nix_qml_import_roots <<< "$NIXPKGS_QT6_QML_IMPORT_PATH"
    _galene_qml_import_roots+=("${_galene_nix_qml_import_roots[@]}")
    unset _galene_nix_qml_import_roots
fi
if [ -n "${QML2_IMPORT_PATH:-}" ]; then
    _galene_qml_extra_roots=()
    IFS=: read -r -a _galene_qml_extra_roots <<< "$QML2_IMPORT_PATH"
    _galene_qml_import_roots+=("${_galene_qml_extra_roots[@]}")
    unset _galene_qml_extra_roots
fi
if [ -n "${QML_IMPORT_PATH:-}" ]; then
    _galene_qml_extra_roots=()
    IFS=: read -r -a _galene_qml_extra_roots <<< "$QML_IMPORT_PATH"
    _galene_qml_import_roots+=("${_galene_qml_extra_roots[@]}")
    unset _galene_qml_extra_roots
fi
for _galene_qtpaths in qtpaths6 qtpaths; do
    if command -v "$_galene_qtpaths" >/dev/null 2>&1; then
        _galene_qml_qt_root="$("$_galene_qtpaths" --query QT_INSTALL_QML 2>/dev/null || true)"
        [ -n "$_galene_qml_qt_root" ] && _galene_qml_import_roots+=("$_galene_qml_qt_root")
        unset _galene_qml_qt_root
        break
    fi
done
unset _galene_qtpaths
_galene_qml_import_roots+=(/usr/lib/qt6/qml /usr/lib64/qt6/qml /usr/local/lib/qt6/qml)
# debian hides qml under a multiarch triplet and ships qtpaths6 in a dev package
for _galene_qml_multiarch in /usr/lib/*-linux-gnu*/qt6/qml; do
    [ -d "$_galene_qml_multiarch" ] && _galene_qml_import_roots+=("$_galene_qml_multiarch")
done
unset _galene_qml_multiarch

_qml_module_available() {
    local module_path="${1//./\/}" root
    for root in "${_galene_qml_import_roots[@]}"; do
        [ -n "$root" ] || continue
        [ -r "$root/$module_path/qmldir" ] && return 0
    done
    return 1
}
