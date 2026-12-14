// %USERPROFILE%\.config\yasb\widgets\GbKeyboard\GbKeyboard.qml
//
// The current keyboard layout, such as US, in a pill with the accent color as its background and dark text on it. It
// follows the window you're typing in.
//
//   Click          a menu of your keyboard layouts, with a button for Windows' keyboard settings at the bottom.
//   Middle click   switch to the next layout.
//
// Everything you'd want to change is in `component Settings`.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    // A glyph of the icon font
    component Glyph: Label {
        property string family
        property real size: 18

        font.family: family
        font.pixelSize: size
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // One row of the menu: a round badge with the layout, its name, and a check on the one in use
    component LayoutRow: Item {
        id: row

        required property Theme theme
        property string family
        property string badge
        property string title
        property string subtitle
        property string checkIcon
        property bool selected: false
        signal clicked

        implicitHeight: 56

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: row.selected ? Qt.alpha(row.theme.colors.accent, 0.20) : "transparent"

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: row.theme.colors.text
                opacity: hit.pressed ? 0.12 : hit.containsMouse ? 0.08 : 0
            }
        }

        Rectangle {
            id: badgeCircle

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: row.selected ? row.theme.colors.accent : row.theme.colors.control

            Label {
                anchors.centerIn: parent
                text: row.badge
                color: row.selected ? row.theme.colors.textOnAccent : row.theme.colors.text
                font.pixelSize: 12
                font.weight: Font.ExtraBold
            }
        }

        Column {
            anchors.left: badgeCircle.right
            anchors.leftMargin: 12
            anchors.right: check.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            Label {
                width: parent.width
                text: row.title
                elide: Text.ElideRight
                color: row.theme.colors.text
                font.pixelSize: 14
                font.weight: Font.ExtraBold
            }

            Label {
                visible: row.subtitle !== ""
                width: parent.width
                text: row.subtitle
                elide: Text.ElideRight
                color: row.selected ? row.theme.colors.accent : row.theme.colors.textSecondary
                font.pixelSize: 12
            }
        }

        Glyph {
            id: check

            visible: row.selected
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            family: row.family
            size: 20
            text: row.checkIcon
            color: row.theme.colors.accent
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }

    component Settings: QtObject {
        required property Theme theme

        // The icon font. Every icon below is a codepoint of it.
        property string iconFamily: "Material Symbols Rounded Filled"
        property string iconCheck: "\ue5ca"         // check
        property string iconSettings: "\ue8b8"      // settings

        // A blurred shadow under the pill, so it stays readable over any wallpaper.
        // Opacity 0 turns it off. Blur is 0 to 1 (about 16 pixels at 1). Offset is in pixels: positive moves the
        // shadow down, negative up.
        property real shadowOpacity: 0.55
        property real shadowBlur: 0.9
        property real shadowOffset: 0

        // What the pill says:
        //   "layout"    the keyboard layout, such as US
        //   "country"   the country of the language, such as US
        //   "language"  the three-letter language code, such as ENG
        // A layout with a long name, such as "United States-International", shows the country instead.
        property string show: "layout"
        property bool uppercase: true
        // The longest layout name that's shown as it is
        property int longestName: 5

        property int pillHeight: 22
        property int minimumWidth: 36
        property int fontSize: 12
        property color fillColor: theme.colors.accent
        property color textColor: theme.colors.textOnAccent

        // The button at the bottom of the menu. This opens Language & region, where keyboards are added and removed.
        // `ms-settings:typing` opens the typing settings instead.
        property string settingsText: "More keyboard settings"
        property string settingsUri: "ms-settings:regionlanguage"

        // The menu
        property int menuWidth: 320
        property color popupColor: theme.popup.background
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    function currentLayout() {
        const layouts = keyboard.layouts
        for (let i = 0; i < layouts.length; i++) {
            if (layouts[i].current)
                return layouts[i]
        }
        return null
    }

    // What a layout is called in the pill and on its badge in the menu
    function nameOf(layout) {
        const language = keyboard.language
        const country = language.country_code !== undefined ? language.country_code : ""
        let text = ""
        if (layout === null)
            text = settings.show === "language" ? (language.iso_language_code || "") : country
        else if (settings.show === "language")
            text = layout.code
        else if (settings.show === "country")
            text = country
        else
            text = layout.layout
        // A long layout name doesn't fit a badge
        if (text.length > settings.longestName && settings.show === "layout")
            text = layout !== null ? layout.code : country
        return settings.uppercase ? text.toUpperCase() : text
    }

    readonly property string label: nameOf(currentLayout())

    // The badge in the menu always shows the layout's own name, whatever the pill is set to
    function badgeOf(layout) {
        const text = layout.layout.length > settings.longestName ? layout.code : layout.layout
        return text.toUpperCase()
    }

    function nextLayout() {
        const layouts = keyboard.layouts
        if (layouts.length < 2)
            return
        let at = 0
        for (let i = 0; i < layouts.length; i++) {
            if (layouts[i].current)
                at = i
        }
        keyboard.rememberWindow()
        keyboard.activate(layouts[(at + 1) % layouts.length].id)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        // The menu takes focus, and the layout is switched for the window you were typing in, so it's remembered now
        keyboard.rememberWindow()
        keyboard.refresh()
        const start = mapToGlobal(0, 0)
        // Centered under the pill and kept inside this bar's screen. A screen to the left of the main one has negative
        // coordinates, so the limits come from the bar's window.
        const window = root.Window.window
        popup.x = Math.round(Math.max(window.x + 8,
            Math.min(window.x + window.width - popup.width - 8, start.x + (width - popup.width) / 2)))
        popup.y = Math.round(bar.edge === "bottom" ? start.y - popup.height - settings.popupGap
            : start.y + height + settings.popupGap)
        popup.open()
    }

    implicitWidth: label === "" ? 0 : pill.width
    implicitHeight: settings.pillHeight
    visible: label !== ""

    // The shadow: the widget is drawn to a layer and a drop shadow is added to it
    layer.enabled: settings.shadowOpacity > 0
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: root.settings.shadowOpacity
        shadowBlur: root.settings.shadowBlur
        shadowVerticalOffset: root.settings.shadowOffset
        blurMax: 16
    }

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    KeyboardLanguage {
        id: keyboard

        updateInterval: 500
    }

    Process {
        id: settingsProcess

        command: "start " + root.settings.settingsUri
    }

    Rectangle {
        id: pill

        anchors.verticalCenter: parent.verticalCenter
        height: root.settings.pillHeight
        width: Math.max(root.settings.minimumWidth, badgeText.implicitWidth + 24)
        radius: height / 2
        color: root.settings.fillColor

        // State layer
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.settings.textColor
            opacity: hit.pressed ? 0.20 : (hit.containsMouse || popup.visible) ? 0.12 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        Label {
            id: badgeText

            anchors.centerIn: parent
            text: root.label
            color: root.settings.textColor
            font.pixelSize: root.settings.fontSize
            font.weight: Font.ExtraBold
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    root.nextLayout()
                else
                    root.togglePopup()
            }
        }
    }

    BackdropPopup {
        id: popup

        // 0 while closed, 1 while open; the surface fades and grows with it
        property real reveal: 0

        width: root.settings.menuWidth
        height: column.implicitHeight + 16
        anchor: root
        theme: root.theme
        font.family: root.theme.popup.font.family
        font.pixelSize: 14
        font.weight: Font.Bold
        backdropItem: surface

        enter: NumberAnimation {
            target: popup
            property: "reveal"
            to: 1
            duration: root.theme.popup.openDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1, 1]
        }
        exit: NumberAnimation {
            target: popup
            property: "reveal"
            to: 0
            duration: root.theme.popup.closeDuration
            easing.type: Easing.InCubic
        }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            opacity: popup.reveal
            scale: 0.94 + 0.06 * popup.reveal
            transformOrigin: Item.Top

            Column {
                id: column

                x: 8
                y: 8
                width: parent.width - 16
                spacing: 2

                Repeater {
                    model: keyboard.layouts

                    delegate: LayoutRow {
                        required property var modelData

                        width: column.width
                        theme: root.theme
                        family: root.settings.iconFamily
                        checkIcon: root.settings.iconCheck
                        badge: root.badgeOf(modelData)
                        title: modelData.name
                        subtitle: modelData.layout
                        selected: modelData.current
                        onClicked: {
                            // Switches the window that was remembered when the menu opened
                            keyboard.activate(modelData.id)
                            popup.close()
                        }
                    }
                }

                // A line between the layouts and the settings button
                Item {
                    width: column.width
                    height: 9

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        height: 1
                        color: root.theme.colors.divider
                    }
                }

                // Windows' keyboard settings
                Item {
                    width: column.width
                    height: 52

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: root.theme.colors.text
                        opacity: settingsHit.pressed ? 0.12 : settingsHit.containsMouse ? 0.08 : 0
                    }

                    Rectangle {
                        id: settingsBadge

                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        height: 40
                        radius: 20
                        color: root.theme.colors.control

                        Glyph {
                            anchors.centerIn: parent
                            family: root.settings.iconFamily
                            size: 22
                            text: root.settings.iconSettings
                            color: root.theme.colors.text
                        }
                    }

                    Label {
                        anchors.left: settingsBadge.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.settings.settingsText
                        elide: Text.ElideRight
                        color: root.theme.colors.text
                        font.pixelSize: 14
                        font.weight: Font.ExtraBold
                    }

                    MouseArea {
                        id: settingsHit

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            settingsProcess.run()
                            popup.close()
                        }
                    }
                }
            }
        }
    }
}
