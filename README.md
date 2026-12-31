# Bazzite dwm-tudor (NVIDIA)

> **Beta:** this project is still being tested. Back up your data before installing.

[Bazzite](https://bazzite.gg/) with the [dwm-tudor](https://github.com/tudorioan1/dwm-tudor) desktop preinstalled: a fast, keyboard-driven tiling setup on top of Bazzite's gaming stack and NVIDIA drivers.

This is an unofficial community image, not affiliated with Bazzite or Universal Blue.

## Features

- **dwm-tudor** tiling window manager with Polybar, Rofi, Dunst and Picom
- Alacritty terminal, Thunar file manager, lock screen, screenshots and wallpaper picker
- Live themes and a Control Center (<kbd>Super</kbd> + <kbd>F1</kbd>)
- KDE Plasma remains available from the login screen
- **Atomic system:** updates are applied as a whole image and can be rolled back

## Requirements

- 64-bit UEFI PC
- NVIDIA **GTX 16-series, RTX 20-series or newer** (the published `latest` image uses the open kernel modules)
- At least 64 GB of disk space
- An internet connection for updates

dwm runs on **X11 only**. There is no Wayland dwm session.

## Install

### Option 1: ISO

1. Get the ISO from [Releases](https://github.com/tudorioan1/bazzite-dwm-tudor/releases) and follow the download, verify and join steps written there.
2. Write it to a USB drive (16 GB or larger) with [Fedora Media Writer](https://github.com/FedoraQt/MediaWriter) or Ventoy.
3. Boot from the USB drive and start **Install to Hard Drive**.
4. Be patient at `Deploying image: layers already present: 0; layers needed: ...`. It can stay unchanged for a long time.

With Secure Boot enabled, the Universal Blue key has to be enrolled. See the [Bazzite documentation](https://docs.bazzite.gg/).

### Option 2: from an existing Bazzite KDE install

```bash
sudo bootc switch ghcr.io/tudorioan1/bazzite-dwm-tudor:latest
systemctl reboot
```

Existing users do not receive the dwm-tudor configuration, so create a new one and log in with it:

```bash
sudo useradd -m -G wheel newuser
sudo passwd newuser
```

## First steps

Log in and pick **dwm** in the session menu. <kbd>Super</kbd> is the Windows key.

| Keys | Action |
| --- | --- |
| <kbd>Super</kbd> + <kbd>/</kbd> | Show all keybindings |
| <kbd>Super</kbd> + <kbd>X</kbd> | Terminal |
| <kbd>Super</kbd> + <kbd>R</kbd> | App launcher |
| <kbd>Super</kbd> + <kbd>B</kbd> | Browser |
| <kbd>Super</kbd> + <kbd>E</kbd> | File manager |
| <kbd>Super</kbd> + <kbd>Q</kbd> | Close window |
| <kbd>Super</kbd> + <kbd>J</kbd> / <kbd>K</kbd> | Focus next / previous window |
| <kbd>Super</kbd> + <kbd>Enter</kbd> | Move window to master |
| <kbd>Super</kbd> + <kbd>1</kbd>–<kbd>6</kbd> | Switch workspace |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>1</kbd>–<kbd>6</kbd> | Send window to workspace |
| <kbd>Super</kbd> + <kbd>M</kbd> | Fullscreen |
| <kbd>Super</kbd> + <kbd>F1</kbd> | Control Center |
| <kbd>Super</kbd> + <kbd>F2</kbd> | Wallpaper picker |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd> | Screenshot of an area |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>L</kbd> | Lock screen |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Q</kbd> | Power menu |

## Customize

Your settings are in `~/.config`. Keybindings live in `hotkeys.toml` and reload as soon as you save. See the [dwm-tudor documentation](https://github.com/tudorioan1/dwm-tudor) for themes and window rules.

## Update and roll back

```bash
sudo bootc upgrade     # download the newest image
systemctl reboot       # apply it
sudo bootc rollback    # return to the previous version, then reboot
```

Updates replace the system, not your personal configuration. The dwm-tudor updater is removed on purpose. For extra apps, prefer Flatpak or Homebrew.

## Problems

[Open an issue](https://github.com/tudorioan1/bazzite-dwm-tudor/issues) with your GPU model, the output of `sudo bootc status` and a description of what happened.

## Credits

[dwm-tudor](https://github.com/tudorioan1/dwm-tudor), [Bazzite](https://github.com/ublue-os/bazzite) and [Universal Blue](https://universal-blue.org/). Each component keeps its own license.
