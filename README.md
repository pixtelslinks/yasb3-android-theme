# YASB 3 Android theme

A YASB 3.0 (beta) config styled after Android 17 / Googlebook OS. One top bar with GlazeWM workspaces and the taskbar
on the left, the clock in the middle, and the system tray, notifications and Quick Settings on the right. The colors
can follow your wallpaper through matugen.

## Requirements

- [YASB](https://github.com/amnweb/yasb) 3.0 (beta)
- Fonts: **Nunito** (Google Fonts) and **Material Symbols Rounded Filled** (the static filled build of Material Symbols
  Rounded). If Windows lists the icon font under another name, set it in `iconFamily` at the top of each widget.
- [GlazeWM](https://github.com/glzr-io/glazewm), only for the workspaces widget. The widget hides itself when GlazeWM
  isn't running.
- [matugen](https://github.com/InioX/matugen), only for colors from the wallpaper. Tested with 4.2.0.

## Install

This replaces your YASB config, so keep a copy of the old one first.

```pwsh
cd ~/.config
mv yasb yasb.bak
git clone https://github.com/pixtelslinks/yasb3-android-theme.git yasb
yasbc reload
```

Without git, download the zip and unpack it into `%USERPROFILE%\.config\yasb`.

## Things to change

The config assumes the user name `pixtelslinks`. Change it in these places:

- `matugen/config.toml`: the two paths.
- `widgets/GbQuickSettings/GbQuickSettings.qml`: `matugenConfig` and `wallpaperFolders` (the folder the wallpaper picker reads).

## What's in it

| Path | What it is |
| --- | --- |
| `config.yaml` | One bar, `panel`, on the top edge, with blur turned on for popups |
| `themes/googlebook.qml` | The theme. Matugen generates this file |
| `layouts/googlebook-panel.qml` | The bar's look, and its right-click menu |
| `widgets/GbGlazewm` | GlazeWM workspaces |
| `widgets/GbTaskbar` | Pinned and open apps |
| `widgets/GbCalendar` | Clock and month calendar |
| `widgets/GbNotifications` | Bell and notification list |
| `widgets/GbQuickSettings` | Status icons and the Quick Settings panel |
| `widgets/Systray` | YASB's system tray with a few settings changed |
| `matugen/` | The matugen config and the theme template |
| `optional/Taskbar` | YASB's own taskbar, restyled. Not used, see Notes |

Every widget has a `Settings` block at the top of its file with the options, including all icon codepoints.

## Using it

**Taskbar**
- Left click: focus the app, minimize it if it's already in front, or start it. With several windows, each click goes to the next one.
- Middle click: start another copy.
- Right click: menu with the app's own items, pin or unpin, close, and end task.
- Hover: live preview of each window.
- Drag a pinned app to reorder the pinned apps. Dragging an open app that isn't pinned onto the pinned ones pins it there.

**Keyboard**
- Win+Alt+A opens Quick Settings and Win+Alt+N opens the notifications. They open on the screen you're working on.
  Windows uses Win+A and Win+N itself, so these are different on purpose. Change them with `hotkey` in the two widgets.

**Quick Settings**
- Tiles with an arrow open a selector in the panel: Internet, Bluetooth, Power profile and Wallpaper. The icon on the Internet and Bluetooth tiles switches them on or off.
- The power button in the top right opens lock, sign out, sleep, hibernate, restart and shut down. Sign out, restart and shut down need a second tap.
- Energy saver is switched with `powercfg`, by setting the battery level it turns on at to 100%. It only has an effect on battery.
- Below the sliders there's a media player while something is playing.

## Colors from the wallpaper

When you pick a wallpaper in the Quick Settings panel, matugen builds a palette from it and writes `themes/googlebook.qml`.
YASB applies the new theme as soon as the file is saved. Dark and light are both in the file, so Windows' own
dark/light setting still decides which is used.

1. Install matugen so that `matugen --version` works in a terminal, or put the full path to `matugen.exe` in
   `matugenPath` in `GbQuickSettings.qml`.
2. Pick a wallpaper.

The included theme was made from a blue, so it looks the same until you change the wallpaper.

`themes/googlebook.qml` is overwritten every time, so don't edit it. Edit `matugen/templates/googlebook.qml` instead.
The transparency of popups and controls is set at the top of that template.

To run it by hand:

```pwsh
matugen image "C:\path\to\wallpaper.png" --config "$HOME\.config\yasb\matugen\config.toml" --source-color-index 0
```

Options in `GbQuickSettings.qml`: `matugenEnabled`, `matugenType` (palette style), `matugenSourceColor`,
`matugenContrast` and `matugenOnStart`.

## Notes

- The bar's right-click menu is solid. Its blur was drawn the wrong size on one setup. `blurMenu` in the layout turns it on.
- YASB's built-in menus, such as the system tray's, can't blur, so they are solid too.
- The status bar isn't blurred, because it's a gradient. `blurBar` in the layout turns it on.
- The taskbar's hover preview is a plain window, so it can't blur and stays solid.
- If blur doesn't work on your system, set `backdrop: false` in `config.yaml` and raise `popupOpacity` and
  `controlOpacity` in the template.
- `optional/Taskbar` is YASB's built-in taskbar with this theme's colors. To use it, copy the folder into `widgets/`
  and put `Taskbar` in `config.yaml` instead of `GbTaskbar`.
