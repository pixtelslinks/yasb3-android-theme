import QtQuick
import QtQuick.Effects
import Yasb.Widgets

// YASB's Taskbar with its settings, restyled for Googlebook. Change any value here.
Taskbar {
    // A blurred shadow under the icons, so they stay readable over any wallpaper. Remove these lines to turn it off.
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.55
        shadowBlur: 1.0
        shadowVerticalOffset: 0
        blurMax: 16
    }

    settings {
        // One button per app holding all its windows, or one per window
        grouping: true
        // The number of windows on a grouped button, from two
        showCount: true
        // The running-window indicator along each button's edge
        showIndicator: true
        // Window titles beside the icons: never, focused (the window in front) or always
        titles: "never"
        titleMaxWidth: 64
        // The preview below replaces the tooltip
        tooltip: false
        // What a middle click on a button does: launch (a new window of the app), close (its window) or none
        middleClick: "launch"
        animation: true
        animationDuration: 300
        // Icon size
        iconSize: 20
        // Only windows on the bar's own screen
        onlyThisScreen: false
        // Leaves out cloaked windows, such as those on other virtual desktops
        onlyVisible: false
        // Leaves out windows that cannot be minimized, such as some dialogs
        strictFiltering: true
        // Windows to leave out, by their exact class, process or title, such as ["Notepad.exe"]
        ignoreClasses: []
        ignoreProcesses: []
        ignoreTitles: []
        // Live previews of a button's windows while the pointer rests on it, after previewDelay milliseconds
        preview: true
        previewDelay: 350
        previewWidth: 240
        // Fades every other window while the pointer rests on a preview, showing that one on the desktop
        peek: true
        // Hides the widget while there is nothing pinned or open
        hideWhenEmpty: false
        spacing: 4
        // Space before and after a button's icon and title, or above and below its icon on a vertical bar
        buttonPadding: 8
        // Space between a button and the bar's top and bottom edges, or its sides on a vertical bar; the button's
        // height is the bar's less this at both edges
        buttonMargin: 3
        buttonRadius: 12
        // The look: the theme's, unless set here
        // Titles take the bar's font; parts set in font replace the bar's
        textColor: theme.colors.text
        // A button under the pointer, pressed, and of the window in front
        hoverColor: theme.colors.hover
        pressedColor: theme.colors.pressed
        // Nothing behind the window in front: its indicator says so
        selectedColor: "transparent"
        // The indicator of the window in front, and of a window asking for attention, which also tints its button
        indicatorColor: theme.colors.accent
        attentionColor: theme.colors.warning
        // The badge with the number of windows on a grouped button
        countColor: theme.colors.border
        countTextColor: Qt.alpha(theme.colors.text, 0.85)
        countFont.pixelSize: 9
        // The right-click menu
        menuWidth: 268
        menuFont: theme.menu.font
        // Glyphs in the right-click menu take the theme's icon font, each part unless the widget file sets it
        menuIconFont.family: theme.bar.iconFont.family
        menuIconFont.weight: theme.bar.iconFont.weight
        menuIconFont.variableAxes: theme.bar.iconFont.variableAxes
        // Emoji shown in place of a menu entry's glyph
        emojiFont.family: "Segoe UI Emoji"
        menuColor: theme.menu.background
        menuBorderColor: theme.menu.border
        menuTextColor: theme.colors.text
        menuRadius: theme.menu.radius
        // Milliseconds the right-click menu takes to fade in
        menuOpenDuration: theme.menu.openDuration
        // The window previews; previewIconFont draws a preview's close glyph, which turns previewCloseTextColor on
        // previewCloseColor while pointed at
        previewColor: theme.popup.background
        previewTextColor: theme.colors.text
        previewSecondaryTextColor: theme.colors.textSecondary
        previewHoverColor: theme.colors.hover
        previewPressedColor: theme.colors.pressed
        previewRadius: 22
        previewFont.family: theme.bar.font.family
        previewFont.pixelSize: 12
        previewFont.weight: Font.Bold
        previewIcons {
            close: "\ue8bb"
        }
        previewIconFont.family: theme.popup.iconFont.family
        previewIconFont.weight: theme.popup.iconFont.weight
        previewIconFont.variableAxes: theme.popup.iconFont.variableAxes
        previewIconFont.pixelSize: 10
        previewCloseColor: "#D93025"
        previewCloseTextColor: "#ffffff"
        previewOpenDuration: theme.popup.openDuration
        previewCloseDuration: theme.popup.closeDuration
    }
}
