import QtQuick
import QtQuick.Effects
import Yasb.Widgets

// YASB's Systray with its settings, restyled for Googlebook. Change any value here.
Systray {
    // A blurred shadow under the icons, so they stay readable over any wallpaper. Remove these lines to turn it off.
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 1.0
        shadowBlur: 1.0
        shadowVerticalOffset: 0
        blurMax: 16
    }

    settings {
        // Chevron glyph shown when the button has no label; rotated to point away from the bar edge.
        chevronIcon: "\ue5cf" // expand_more in Material Symbols, the same glyphs the other widgets use
        // Button label; empty shows the chevron.
        //
        // The chevron has no size of its own (it follows `iconSize`, which also sizes the tray icons), so this uses a
        // label instead: Material Symbols' expand_more and expand_less, drawn with `font` below. They point away from
        // a top bar. On a bottom bar, swap the two.
        labelCollapsed: "\ue5cf"
        labelExpanded: "\ue5ce"
        // Button side relative to pinned icons: left or right (top or bottom on a vertical bar).
        labelPosition: "left"
        // Also the size of the app icons in the tray
        iconSize: 18
        // Modifier used to pin or unpin an icon: ctrl, alt, or shift.
        pinModifier: "alt"
        iconsPerRow: 5
        // Popup alignment relative to the button: left, right, or center.
        popupAlignment: "center"
        // Windows' own battery, volume and network icons
        showBattery: false
        showVolume: false
        showNetwork: false
        // Process names without .exe, matched case-insensitively (for example, ["discord"]).
        hideIcons: []
        tooltip: true
        // Use the Explorer hook instead of the legacy tray window; the first widget sets this for all bars.
        useHook: true
        hoveredColor: theme.colors.hover
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        textColor: theme.colors.text
        // The font of the label, so the size of the chevron
        font.family: "Material Symbols Rounded Filled"
        font.pixelSize: 26
        font.weight: Font.Bold
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        iconFont.family: "Material Symbols Rounded Filled"
        iconFont.weight: Font.Bold
        // The popup: the theme's, unless set here
        popupColor: theme.popup.background
        popupBorderColor: theme.popup.border
        popupRadius: theme.popup.radius
        popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        popupFont.weight: Font.Bold
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        popupSmallFont.weight: Font.Bold
        popupOpenDuration: theme.popup.openDuration
        popupCloseDuration: theme.popup.closeDuration
        // The right-click menu: the theme's, unless set here
        menuColor: theme.menu.background
        menuBorderColor: theme.menu.border
        menuTextColor: theme.colors.text
        menuRadius: theme.menu.radius
        menuFont: theme.menu.font
        // Milliseconds the right-click menu takes to fade in
        menuOpenDuration: theme.menu.openDuration
        popupTextColor: theme.colors.text
        popupTertiaryTextColor: theme.colors.textTertiary
    }
}
