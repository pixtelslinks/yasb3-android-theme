// %USERPROFILE%\.config\yasb\widgets\GbCalendar\GbCalendar.qml
//
// Date and time, centered in the bar like GNOME's clock. Click it for a month calendar.
// Everything you'd want to change is in `component Settings`.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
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

    component NavButton: Item {
        id: nav

        required property Theme theme
        property string family
        property string icon
        signal clicked

        width: 40
        height: 40

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: nav.theme.colors.text
            opacity: hit.pressed ? 0.10 : hit.containsMouse ? 0.08 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        Glyph {
            anchors.centerIn: parent
            family: nav.family
            size: 22
            text: nav.icon
            color: nav.theme.colors.textSecondary
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }

    component Settings: QtObject {
        required property Theme theme

        // The icon font. Every icon below is a codepoint of it.
        property string iconFamily: "Material Symbols Rounded Filled"

        // A blurred shadow under everything in the widget, so it stays readable over any wallpaper.
        // Opacity 0 turns it off. Blur is 0 to 1 (about 16 pixels at 1). Offset is in pixels: positive moves the
        // shadow down, negative up.
        property real shadowOpacity: 0.55
        property real shadowBlur: 0.9
        property real shadowOffset: 0

        // Qt date and time patterns, as in QDateTime::toString()
        property string dateFormat: "ddd, MMM d"
        property string timeFormat: "h:mm AP"
        property bool showTime: true

        // Material Symbols Rounded codepoints: chevron_left, chevron_right
        property string iconPrev: "\ue5cb"
        property string iconNext: "\ue5cc"

        property int pillHeight: 28
        property color textColor: theme.colors.text
        // The time. The same as the date; for a quieter time, use theme.colors.textSecondary.
        property color timeColor: theme.colors.text
        property color hoverColor: theme.colors.hover
        property color pressedColor: theme.colors.pressed

        // The popup. Seven day columns of `cellSize`, plus 16 pixels of padding on each side
        property int cellSize: 42
        property int cellHeight: 40
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property color todayColor: theme.colors.accent
        property color onTodayColor: theme.colors.textOnAccent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    property date now: new Date()
    property int viewMonth: now.getMonth()
    property int viewYear: now.getFullYear()

    // Changes only when the day does, so the calendar isn't rebuilt every second
    readonly property string todayKey: now.getFullYear() + "-" + now.getMonth() + "-" + now.getDate()
    readonly property var cells: buildCells()

    function buildCells() {
        const firstDay = Qt.locale().firstDayOfWeek
        const offset = (new Date(viewYear, viewMonth, 1).getDay() - firstDay + 7) % 7
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(viewYear, viewMonth, 1 - offset + i)
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === viewMonth,
                key: d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate()
            })
        }
        return out
    }

    function shiftMonth(delta) {
        let m = viewMonth + delta
        let y = viewYear
        while (m < 0) {
            m += 12
            y--
        }
        while (m > 11) {
            m -= 12
            y++
        }
        viewMonth = m
        viewYear = y
    }

    function resetView() {
        viewMonth = now.getMonth()
        viewYear = now.getFullYear()
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        resetView()
        const start = mapToGlobal(0, 0)
        // Kept inside this bar's screen. A screen to the left of the main one has negative coordinates, so the limits
        // come from the bar's window, not from 0.
        const window = root.Window.window
        popup.x = Math.round(Math.max(window.x + 8,
            Math.min(window.x + window.width - popup.width - 8, start.x + (width - popup.width) / 2)))
        popup.y = Math.round(bar.edge === "bottom" ? start.y - popup.height - settings.popupGap
            : start.y + height + settings.popupGap)
        popup.open()
    }

    implicitWidth: pill.width
    implicitHeight: settings.pillHeight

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

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Rectangle {
        id: pill

        anchors.verticalCenter: parent.verticalCenter
        // First shadow pass. The widget as a whole gets a second one, which together make the shadow strong enough to
        // see on thin text.
        layer.enabled: root.settings.shadowOpacity > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: root.settings.shadowOpacity
            shadowBlur: root.settings.shadowBlur
            shadowVerticalOffset: root.settings.shadowOffset
            blurMax: 16
        }
        height: root.settings.pillHeight
        width: content.implicitWidth + 24
        radius: height / 2
        color: hit.pressed ? root.settings.pressedColor
            : (hit.containsMouse || popup.visible) ? root.settings.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: 8

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(root.now, root.settings.dateFormat)
                color: root.settings.textColor
                font.weight: Font.ExtraBold
            }

            Label {
                visible: root.settings.showTime
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(root.now, root.settings.timeFormat)
                color: root.settings.timeColor
                font.weight: Font.ExtraBold
            }
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePopup()
        }
    }

    BackdropPopup {
        id: popup

        // 0 while closed, 1 while open; the surface fades and grows with it
        property real reveal: 0

        width: root.settings.cellSize * 7 + 32
        height: col.implicitHeight + 28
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
            // No outline: the thin line around a popup looked like a window border
            border.width: 0
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.94 + 0.06 * popup.reveal
            transformOrigin: Item.Top

            Column {
                id: col

                x: 16
                y: 12
                width: parent.width - 32
                spacing: 4

                // Month and year, with previous and next. Click the title to jump back to today.
                Item {
                    width: col.width
                    height: 48

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.locale().monthName(root.viewMonth) + " " + root.viewYear
                        color: root.settings.textColor
                        font.pixelSize: 18
                        font.weight: Font.ExtraBold

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.resetView()
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        NavButton {
                            theme: root.theme
                            family: root.settings.iconFamily
                            icon: root.settings.iconPrev
                            onClicked: root.shiftMonth(-1)
                        }

                        NavButton {
                            theme: root.theme
                            family: root.settings.iconFamily
                            icon: root.settings.iconNext
                            onClicked: root.shiftMonth(1)
                        }
                    }
                }

                // S M T W T F S, starting on the locale's first day of the week
                Row {
                    Repeater {
                        model: 7

                        delegate: Label {
                            required property int index

                            width: root.settings.cellSize
                            height: 28
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: Qt.locale().dayName((Qt.locale().firstDayOfWeek + index) % 7, Locale.NarrowFormat)
                            color: root.theme.colors.textTertiary
                            font.pixelSize: 12
                            font.weight: Font.ExtraBold
                        }
                    }
                }

                Grid {
                    columns: 7

                    Repeater {
                        model: root.cells

                        delegate: Item {
                            id: cell

                            required property var modelData

                            readonly property bool isToday: modelData.key === root.todayKey

                            width: root.settings.cellSize
                            height: root.settings.cellHeight

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width, parent.height) - 2
                                height: width
                                radius: width / 2
                                color: root.settings.todayColor
                                visible: cell.isToday
                            }

                            Label {
                                anchors.centerIn: parent
                                text: cell.modelData.day
                                color: cell.isToday ? root.settings.onTodayColor
                                    : cell.modelData.inMonth ? root.settings.textColor : root.theme.colors.textDisabled
                                font.weight: cell.isToday ? Font.ExtraBold : Font.Bold
                            }
                        }
                    }
                }
            }
        }
    }
}
