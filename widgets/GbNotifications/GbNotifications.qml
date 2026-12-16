// %USERPROFILE%\.config\yasb\widgets\GbNotifications\GbNotifications.qml
//
// A bell beside the status icons, which gets a dot while there are notifications. Click it for a list of them:
//
//   Click a notification    does what it does in Windows (opens its app or link), and removes it.
//   The X on a notification removes it without opening it.
//   Clear all               removes every notification from Windows' notification center.
//
// The bell turns into a crossed-out one while Do Not Disturb is on.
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

    // An image with rounded corners
    component RoundedImage: Item {
        id: rounded

        property alias source: image.source
        property real radius: 14

        Image {
            id: image

            anchors.fill: parent
            visible: false
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
        }

        MultiEffect {
            anchors.fill: parent
            source: image
            maskEnabled: true
            maskSource: mask
        }

        Item {
            id: mask

            anchors.fill: parent
            layer.enabled: true
            visible: false

            Rectangle {
                anchors.fill: parent
                radius: rounded.radius
                color: "black"
            }
        }
    }

    // A small round button
    component IconButton: Item {
        id: button

        required property Theme theme
        property string family
        property string icon
        property real size: 32
        signal clicked

        implicitWidth: size
        implicitHeight: size

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: button.theme.colors.text
            opacity: hit.pressed ? 0.14 : hit.containsMouse ? 0.10 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        Glyph {
            anchors.centerIn: parent
            family: button.family
            size: 18
            text: button.icon
            color: button.theme.colors.textSecondary
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    // One notification
    component NotificationCard: Item {
        id: card

        required property Theme theme
        property string family
        property string closeIcon
        property string appName
        property string appIcon
        property string timeText
        property string title
        property string body
        property string logo
        property bool logoCircle: false
        property string picture
        signal activated
        signal dismissed

        implicitHeight: content.implicitHeight + 28

        Rectangle {
            anchors.fill: parent
            radius: 24
            color: card.theme.colors.control

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: card.theme.colors.text
                opacity: cardHit.pressed ? 0.10 : cardHit.containsMouse ? 0.06 : 0
            }
        }

        MouseArea {
            id: cardHit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.activated()
        }

        Column {
            id: content

            x: 16
            y: 14
            width: parent.width - 32
            spacing: 6

            // App, time, and the X
            Item {
                width: content.width
                height: 24

                Row {
                    anchors.left: parent.left
                    anchors.right: closeButton.left
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Image {
                        visible: card.appIcon !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        source: card.appIcon
                        sourceSize.width: 32
                        sourceSize.height: 32
                        asynchronous: true
                        smooth: true
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, content.width - 100)
                        text: card.appName !== "" ? card.appName : "Notification"
                        elide: Text.ElideRight
                        color: card.theme.colors.textSecondary
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·  " + card.timeText
                        color: card.theme.colors.textTertiary
                        font.pixelSize: 12
                    }
                }

                IconButton {
                    id: closeButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: 28
                    theme: card.theme
                    family: card.family
                    icon: card.closeIcon
                    onClicked: card.dismissed()
                }
            }

            // Text, and the notification's own logo on the right
            Item {
                width: content.width
                height: Math.max(textColumn.implicitHeight, card.logo !== "" ? 48 : 0)
                visible: card.title !== "" || card.body !== ""

                Column {
                    id: textColumn

                    anchors.left: parent.left
                    anchors.right: logoImage.visible ? logoImage.left : parent.right
                    anchors.rightMargin: logoImage.visible ? 12 : 0
                    spacing: 2

                    Label {
                        visible: card.title !== ""
                        width: parent.width
                        text: card.title
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        color: card.theme.colors.text
                        font.pixelSize: 14
                        font.weight: Font.ExtraBold
                    }

                    Label {
                        visible: card.body !== ""
                        width: parent.width
                        text: card.body
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        color: card.theme.colors.textSecondary
                        font.pixelSize: 13
                    }
                }

                RoundedImage {
                    id: logoImage

                    visible: card.logo !== ""
                    anchors.right: parent.right
                    width: 48
                    height: 48
                    radius: card.logoCircle ? 24 : 12
                    source: card.logo
                }
            }

            RoundedImage {
                visible: card.picture !== ""
                width: content.width
                height: 140
                radius: 14
                source: card.picture
            }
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

        // Material Symbols Rounded codepoints. They are the same in the Filled build, which is what `iconFamily` names.
        property string iconBell: "\ue7f4"          // notifications
        property string iconBellUnread: "\uf4fe"    // notifications_unread: the bell with a dot
        property string iconBellOff: "\ue7f6"       // notifications_off
        property string iconClose: "\ue5cd"         // close
        property string iconClearAll: "\ue0b8"      // clear_all

        // The bell on the bar
        property int pillHeight: 28
        property real iconSize: 16
        property color iconColor: theme.colors.text
        property color hoverColor: theme.colors.hover
        property color pressedColor: theme.colors.pressed
        // The panel
        // A keyboard shortcut for the panel, from anywhere in Windows. "" for none. Win+N is Windows' own notification
        // center, and YASB can't take a shortcut Windows already uses, so this is Win+Alt+N, which Windows leaves free.
        property string hotkey: "win+alt+n"

        property int panelWidth: 392
        // The tallest the list gets before it scrolls
        property int listMaxHeight: 460
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    // For "5m", "2h", "3d". Refreshed while the panel is open.
    property real now: Date.now()

    function timeAgo(ms) {
        const seconds = Math.max(0, (now - ms) / 1000)
        if (seconds < 60)
            return "now"
        if (seconds < 3600)
            return Math.floor(seconds / 60) + "m"
        if (seconds < 86400)
            return Math.floor(seconds / 3600) + "h"
        return Math.floor(seconds / 86400) + "d"
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        now = Date.now()
        center.refresh()
        const window = root.Window.window
        const start = mapToGlobal(0, 0)
        // The right edge lines up with the Quick Settings panel's
        popup.x = Math.round(Math.max(window.x + 8, window.x + window.width - popup.width - 10))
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

    NotificationCenter {
        id: center
    }

    // Opens and closes the panel. Only the bar on the screen with the window you're using answers.
    Hotkey {
        keys: root.settings.hotkey
        screen: "active"
        onActivated: root.togglePopup()
    }

    Timer {
        interval: 30000
        running: popup.visible
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Rectangle {
        id: pill

        anchors.verticalCenter: parent.verticalCenter
        height: root.settings.pillHeight
        width: height + 8
        radius: height / 2
        color: hit.pressed ? root.settings.pressedColor
            : (hit.containsMouse || popup.visible) ? root.settings.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        // First shadow pass. The widget as a whole gets a second one, which together make the shadow strong enough to
        // see on thin glyphs.
        layer.enabled: root.settings.shadowOpacity > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: root.settings.shadowOpacity
            shadowBlur: root.settings.shadowBlur
            shadowVerticalOffset: root.settings.shadowOffset
            blurMax: 16
        }

        // The bell: the plain one, the one with a dot while there are notifications, or the crossed-out one while
        // Do Not Disturb is on
        Glyph {
            id: bell

            anchors.centerIn: parent
            family: root.settings.iconFamily
            size: root.settings.iconSize
            text: center.doNotDisturb ? root.settings.iconBellOff
                : center.count > 0 ? root.settings.iconBellUnread : root.settings.iconBell
            color: root.settings.iconColor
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

        width: root.settings.panelWidth
        height: col.implicitHeight + 32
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
            transformOrigin: Item.TopRight

            Column {
                id: col

                x: 16
                y: 16
                width: parent.width - 32
                spacing: 12

                // Title, and Clear all
                Item {
                    width: col.width
                    height: 40

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        color: root.theme.colors.text
                        font.pixelSize: 18
                        font.weight: Font.ExtraBold
                    }

                    Rectangle {
                        visible: center.notifications.length > 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: clearRow.implicitWidth + 28
                        height: 40
                        radius: 20
                        color: root.theme.colors.control

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: root.theme.colors.text
                            opacity: clearHit.pressed ? 0.10 : clearHit.containsMouse ? 0.08 : 0
                        }

                        Row {
                            id: clearRow

                            anchors.centerIn: parent
                            spacing: 8

                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                family: root.settings.iconFamily
                                size: 20
                                text: root.settings.iconClearAll
                                color: root.theme.colors.text
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Clear all"
                                color: root.theme.colors.text
                                font.pixelSize: 13
                                font.weight: Font.ExtraBold
                            }
                        }

                        MouseArea {
                            id: clearHit

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: center.clearAll()
                        }
                    }
                }

                // When there's nothing to show
                Column {
                    visible: center.notifications.length === 0
                    width: col.width
                    spacing: 8
                    topPadding: 24
                    bottomPadding: 28

                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        family: root.settings.iconFamily
                        size: 44
                        text: root.settings.iconBellOff
                        color: root.theme.colors.textTertiary
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !center.allowed ? "Notification access is off in Windows"
                            : center.count > 0 ? center.count + " in Windows' notification center"
                            : "No notifications"
                        color: root.theme.colors.textSecondary
                    }

                    // Windows counts notifications this list can't read, so offer its own notification center
                    Rectangle {
                        visible: center.count > 0 || !center.allowed
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: openLabel.implicitWidth + 32
                        height: 40
                        radius: 20
                        color: root.theme.colors.control

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: root.theme.colors.text
                            opacity: openHit.pressed ? 0.10 : openHit.containsMouse ? 0.08 : 0
                        }

                        Label {
                            id: openLabel

                            anchors.centerIn: parent
                            text: "Open notification center"
                            color: root.theme.colors.text
                            font.pixelSize: 13
                            font.weight: Font.ExtraBold
                        }

                        MouseArea {
                            id: openHit

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                popup.close()
                                center.openNotificationCenter()
                            }
                        }
                    }
                }

                Item {
                    id: scrollWrap

                    visible: center.notifications.length > 0
                    width: col.width
                    height: Math.min(cards.implicitHeight, root.settings.listMaxHeight)

                    Flickable {
                        id: scroll

                        property real wheelStep: 72
                        property real wheelTargetY: 0

                        function clampY(y) {
                            const maxY = Math.max(originY, originY + contentHeight - height)
                            return Math.max(originY, Math.min(maxY, y))
                        }

                        anchors.fill: parent
                        contentHeight: cards.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        layer.enabled: contentHeight > height
                        layer.smooth: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: scrollMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1
                        }

                    onDraggingChanged: {
                        if (dragging)
                            wheelAnim.stop()
                    }
                    onVisibleChanged: {
                        if (!visible)
                            wheelAnim.stop()
                    }
                    onContentHeightChanged: {
                        if (!wheelAnim.running)
                            return
                        const clamped = clampY(wheelTargetY)
                        if (clamped !== wheelTargetY) {
                            wheelTargetY = clamped
                            wheelAnim.to = clamped
                            wheelAnim.restart()
                        }
                    }

                    NumberAnimation {
                        id: wheelAnim

                        target: scroll
                        property: "contentY"
                        duration: 110
                        easing.type: Easing.OutCubic
                    }

                    WheelHandler {
                        onWheel: event => {
                            if (scroll.contentHeight <= scroll.height) {
                                event.accepted = false
                                return
                            }

                            if (event.pixelDelta.y !== 0) {
                                wheelAnim.stop()
                                scroll.contentY = scroll.clampY(scroll.contentY - event.pixelDelta.y)
                                event.accepted = true
                                return
                            }

                            const delta = event.angleDelta.y / 120 * scroll.wheelStep
                            if (delta === 0) {
                                event.accepted = false
                                return
                            }

                            const baseY = wheelAnim.running ? scroll.wheelTargetY : scroll.contentY
                            scroll.wheelTargetY = scroll.clampY(baseY - delta)
                            wheelAnim.to = scroll.wheelTargetY
                            wheelAnim.restart()
                            event.accepted = true
                        }
                    }

                    Column {
                        id: cards

                        width: scroll.width
                        spacing: 8

                        Repeater {
                            model: center.notifications

                            delegate: NotificationCard {
                                required property var modelData

                                width: cards.width
                                theme: root.theme
                                family: root.settings.iconFamily
                                closeIcon: root.settings.iconClose
                                appName: modelData.appName
                                appIcon: modelData.icon
                                timeText: root.timeAgo(modelData.time)
                                title: modelData.title
                                body: modelData.body
                                logo: modelData.logo
                                logoCircle: modelData.logoCircle
                                picture: modelData.hero !== "" ? modelData.hero : modelData.image
                                onActivated: {
                                    popup.close()
                                    center.activate(modelData.id)
                                }
                                    onDismissed: center.dismiss(modelData.id)
                                }
                            }
                        }
                    }

                    Item {
                        id: scrollMask

                        anchors.fill: parent
                        layer.enabled: true
                        layer.smooth: true
                        visible: false

                        Rectangle {
                            anchors.fill: parent
                            radius: 24
                            antialiasing: true
                            color: "black"
                        }
                    }
                }
            }
        }
    }
}
