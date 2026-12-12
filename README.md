# YASB 3.0 · Googlebook / Android 17

A GNOME-style top panel with Googlebook / Android 17 styling: GlazeWM workspaces and your apps on the left, the clock
in the center, Quick Settings on the right. The bar is a soft black-to-clear scrim over the wallpaper, and solid while
a window is maximized. Material 3 Expressive, in Google's tonal blue, following Windows' light and dark mode.
Nothing is blurred, and there's no dock.

## Install

1. Install two fonts: **Nunito** (Google Fonts) and **Material Symbols Rounded Filled**, the static filled build of
   Material Symbols Rounded. It has the same codepoints as the regular font. If Windows lists it under another name,
   put that name in `iconFamily` at the top of each widget.
2. Copy the contents of this folder into `%USERPROFILE%\.config\yasb\` (back up your own `config.yaml` first).
   You end up with `config.yaml`, `themes\googlebook.qml`, `layouts\googlebook-panel.qml` and six folders in `widgets\`.
3. YASB reloads on save. Or run `yasbc reload`. If something doesn't show, run `yasbc log`.

## What's in it

| File | What it is |
| --- | --- |
| `themes/googlebook.qml` | Colors, fonts and the Nunito and Material Symbols Rounded Filled fonts |
| `layouts/googlebook-panel.qml` | The top panel: scrim gradient, solid while a window is maximized, and its right-click menu |
| `widgets/GbCalendar` | Clock, with a month calendar |
| `widgets/GbQuickSettings` | Status cluster and the Quick Settings panel, with selectors for Wi-Fi, Bluetooth, power profile and sound output, and a media player |
| `widgets/GbGlazewm` | GlazeWM workspaces: a pill for the current one, tonal pills with window icons, dots for empty ones |
| `widgets/GbNotifications` | A bell with a red dot, and the list of notifications |
| `widgets/GbTaskbar` | Pinned and open apps, with a right-click menu and hover previews |

The system tray is YASB's built-in `Systray`, with a copy in `widgets\Systray` that restyles it.

## Quick Settings tiles

On a tile with a chevron (Internet, Bluetooth), the icon switches the feature and the rest of the tile opens a selector.
Power profile opens its selector from anywhere on the tile. The arrow at the top of a selector goes back.

## Taskbar

Left click focuses, middle click starts another copy, right click opens the menu (pin, close, the app's own items),
and hovering shows live previews. `optional\Taskbar` is YASB's own Taskbar, restyled, in case you'd rather use it
(put `Taskbar` in the config instead of `GbTaskbar`). YASB doesn't load that folder.

## Colors from the wallpaper (matugen)

When you pick a wallpaper in Quick Settings, [matugen](https://github.com/InioX/matugen) makes a Material You palette
from it, writes `themes\googlebook.qml`, and YASB applies the new colors as soon as the file is saved. It follows
Windows' dark and light mode by itself, because the theme holds both palettes.

Setup:

1. Install matugen so that `matugen --version` works in a terminal (this config was tested against matugen 4.2.0), or
   put the full path to `matugen.exe` in `matugenPath` in `widgets\GbQuickSettings\GbQuickSettings.qml`.
2. Keep the `matugen` folder where it is, in `%USERPROFILE%\.config\yasb\`. If your user name isn't `pixtelslinks`,
   change it in `matugen\config.toml` (two lines) and in `matugenConfig` in the Quick Settings widget.
3. Pick a wallpaper in Quick Settings. The theme changes a moment later.

`themes\googlebook.qml` is generated, and edits to it are lost the next time. To change the theme, edit
`matugen\templates\googlebook.qml`. It's the same theme with placeholders in place of the colors, and the amounts of
transparency at the top. The theme that's included was made from a blue, so it looks as before until you change the
wallpaper.

To make the theme by hand: `matugen image "C:\path\to\wallpaper.png" --config "%USERPROFILE%\.config\yasb\matugen\config.toml" --source-color-index 0`

Settings, in `GbQuickSettings.qml`: `matugenEnabled` (off to stop following the wallpaper), `matugenType` (the palette:
tonal-spot is Android's, expressive and vibrant are more colorful), `matugenSourceColor` (which of the wallpaper's main
colors, 0 to 4), `matugenContrast` and `matugenOnStart`.

## See-through popups and blur

`backdrop: true` in `config.yaml` blurs what's behind the popups. The status bar itself isn't blurred, because it's a
see-through gradient (`blurBar` in `layouts\googlebook-panel.qml` turns that on). The bar's own right-click menu is solid
(`blurMenu` there turns the blur on), and so are YASB's built-in menus, such as the system tray's, which can't blur. How see-through things are is set at the top
of the template: `popupOpacity`, `menuOpacity` and `controlOpacity`, which covers tiles that are off, slider tracks and
round buttons. Without blur, raise them. The popups have no outline; to give them one, set `popup.border` and `menu.border` in the template to `colors.border`, and `border.width` to 1 in the widgets. The taskbar's hover preview is a plain window with no blur, so it stays solid.

## Keyboard shortcuts

Win+Alt+A opens Quick Settings and Win+Alt+N opens the notifications, from anywhere in Windows. The panel opens on the screen
with the window you're using, and pressing the keys again closes it. They're Win+Alt rather than Win+A and Win+N because
Windows uses those two for its own panels, and YASB can't take a shortcut that Windows or another program already has.
If a shortcut can't be registered, YASB logs a warning (`yasbc log`) and nothing else happens. Change them with `hotkey` in
`GbQuickSettings.qml` and `GbNotifications.qml`. `""` turns one off.

## Customizing

Every widget has a `component Settings` at the top with its options, including each icon codepoint. To use another
icon font, change `iconFamily` and the codepoints in each widget. The theme keeps YASB's default icon font on purpose,
because YASB's right-click menu uses it.
