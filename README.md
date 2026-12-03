# Galene

![Screenshot](./assets/screenshot-showcase.png)

## What this is

My personal Quickshell/QML desktop shell, based off [s3rven/silere-shell](https://github.com/s3rven/silere-shell) for Hyprland on NixOS.

> [!note]
> Galene is like 90% AI generated/maintained. Not really interested in learning quickshell, but if you find/see any issues do let me know

The shell requires Quickshell 0.3.1 or newer. Though, Galene pins a slightly newer build so it can access features like Hyprland’s workspace IDs and the ability to report when the session unlocks, so it can exit the lock-screen program. Before updating Galene in `nixos-config`, make sure `nixos-config` uses the same Quickshell revision as what Galene pins or a newer one.

[`nixos-config`](https://github.com/OlaoluwaM/nixos-config) builds Galene from a pinned commit on this repository’s main branch.

The shell keeps its settings and notification history in `~/.config/galene`.

On top of silere-shell, Galene carries its own features:

- a keybindings viewer
- a redesigned media surface
- a screen-recording indicator
- a wallpaper picker
- adaptive frosted glass that follows a sample of the wallpaper
- a sound settings section
- a lock screen, `lock.qml`: its own short-lived process beside `shell.qml`,
  started for each lock by nixos-config's `hypr-shell-lock` wrapper, with hyprlock
  as the fallback
- packaging hooks that allow for some declarative configuration

## Pinning from nixos-config

Run these steps when updating the Galene version used by `nixos-config`:

1. Push the Galene changes to `main`.
2. From `~/nixos-config`, run `nix flake update galene`. Check that the new `rev` in `flake.lock` matches the commit you pushed.
3. If Galene added or removed a setting, update [`desktop-shell.nix`](https://github.com/OlaoluwaM/nixos-config/blob/HEAD/modules/home-manager/hyprland/modules/desktop-shell.nix) so the generated defaults match. Include this change and the flake update in the same rebuild.
4. Commit the lockfile on its own with `chore: Re-lock galene for <what changed>`.
5. Rebuild.
