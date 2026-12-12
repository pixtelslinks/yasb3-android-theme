// %USERPROFILE%\.config\yasb\widgets\GbGlazewm\GbGlazewm.qml
//
// GlazeWM workspaces, in the Googlebook style, like GNOME's workspace indicator: the workspace you're on is a pill
// in the accent color, workspaces with windows are tonal pills, and empty ones are small dots. Each pill holds the
// workspace's name and, optionally, the icons of its windows.
//
//   Click          go to that workspace.
//   Scroll         go to the previous or next workspace.
//
// The widget takes no room while GlazeWM isn't running.
// Everything you'd want to change is in `component Settings`.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Themes

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // A blurred shadow under everything in the widget, so it stays readable over any wallpaper.
        // Opacity 0 turns it off. Blur is 0 to 1 (about 16 pixels at 1). Offset is in pixels: positive moves the
        // shadow down, negative up.
        property real shadowOpacity: 0.55
        property real shadowBlur: 0.9
        property real shadowOffset: 0

        property string serverUri: "ws://localhost:6123"
        // true: only this screen's workspaces. false: the workspaces of every monitor.
        property bool monitorExclusive: true
        // The icons of the windows in each workspace, and how many to show
        property bool showIcons: true
        property int maxIcons: 3
        property bool hideDuplicateIcons: true
        property bool hideFloatingIcons: false
        property int iconSize: 16
        // A shadow under the window icons in the workspace you're on, so they stand out from the accent color.
        // Opacity 0 turns it off. Blur is 0 to 1 (about 8 pixels at 1). Offset is in pixels, positive moving it down.
        property real iconShadowOpacity: 0.6
        property real iconShadowBlur: 0.6
        property real iconShadowOffset: 1

        // A divider after the workspaces, to separate them from the widget that follows
        property bool dividerAfter: true
        property int dividerGapBefore: 14
        property int dividerGapAfter: 8
        property int dividerHeight: 16
        property color dividerColor: theme.colors.divider

        property int pillHeight: 26
        property int dotSize: 10
        property int spacing: 4
        property color focusedColor: theme.colors.accent
        property color focusedTextColor: theme.colors.textOnAccent
        // Workspaces with windows, and the ones shown on another monitor
        // A see-through tint of the accent color. 0.16 was the original, which was too faint; 1.0 would be solid.
        property color populatedColor: Qt.alpha(theme.colors.accent, 0.36)
        property color textColor: theme.colors.text
        // Empty workspaces
        property color emptyColor: Qt.alpha(theme.colors.text, 0.60)
        property color hoverColor: theme.colors.hover
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    // The widget draws the workspaces from a stable list of names, because GlazeWM's list is replaced on every change.
    // Building the pills straight from it would rebuild every pill, and reload every icon, each time.
    ListModel {
        id: order
    }

    // The room the divider takes: the gap before it, the line, and the gap after it
    readonly property real dividerWidth: settings.dividerAfter && order.count > 0
        ? settings.dividerGapBefore + 1 + settings.dividerGapAfter : 0

    function indexOfWorkspace(name, list) {
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === name)
                return i
        }
        return -1
    }

    // Brings `order` in line with the workspaces by removing, moving and inserting rows, never by rebuilding them
    function syncOrder() {
        const names = glaze.workspaces.map(w => w.name)
        for (let i = order.count - 1; i >= 0; i--) {
            if (names.indexOf(order.get(i).wsName) < 0)
                order.remove(i)
        }
        for (let i = 0; i < names.length; i++) {
            if (i < order.count && order.get(i).wsName === names[i])
                continue
            let found = -1
            for (let j = i + 1; j < order.count; j++) {
                if (order.get(j).wsName === names[i]) {
                    found = j
                    break
                }
            }
            if (found >= 0)
                order.move(found, i, 1)
            else
                order.insert(i, { wsName: names[i] })
        }
    }

    implicitWidth: glaze.connected ? row.implicitWidth + dividerWidth : 0
    implicitHeight: settings.pillHeight
    visible: glaze.connected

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

    GlazewmWorkspaceList {
        id: glaze

        serverUri: root.settings.serverUri
        screenName: root.bar.screenName
        monitorExclusive: root.settings.monitorExclusive
        appIcons: ({
            enabledPopulated: root.settings.showIcons,
            enabledActive: root.settings.showIcons,
            enabledFocused: root.settings.showIcons,
            maxIcons: root.settings.maxIcons,
            hideFloating: root.settings.hideFloatingIcons,
            hideDuplicates: root.settings.hideDuplicateIcons
        })
    }

    // Waits for a burst of changes to end, then updates the pills once
    Timer {
        id: settle

        interval: 40
        onTriggered: root.syncOrder()
    }

    Connections {
        target: glaze

        function onWorkspacesChanged() {
            settle.restart()
        }
    }

    Component.onCompleted: settle.restart()

    Rectangle {
        visible: root.dividerWidth > 0
        x: row.implicitWidth + root.settings.dividerGapBefore
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: root.settings.dividerHeight
        color: root.settings.dividerColor
    }

    // Scrolling anywhere on the widget changes workspace. Scroll up goes to the previous one.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => glaze.switchWorkspace(wheel.angleDelta.y)
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        spacing: root.settings.spacing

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

        Repeater {
            model: order

            delegate: Item {
                id: slot

                required property string wsName

                // This workspace's live data, or null for a moment after it's gone
                readonly property int position: root.indexOfWorkspace(wsName, glaze.workspaces)
                readonly property var ws: position >= 0 ? glaze.workspaces[position] : null
                readonly property bool focused: ws !== null && ws.focused
                readonly property bool populated: ws !== null && (ws.windowCount > 0 || ws.displayed)
                readonly property var icons: ws !== null ? ws.icons : []
                readonly property string label: ws === null ? "" : ws.displayName !== "" ? ws.displayName : ws.name
                // Empty and not in front: just a dot
                readonly property bool isDot: !focused && !populated

                visible: ws !== null
                // A dot gets a little room on each side, so it's easy to click
                width: ws === null ? 0 : pill.width + (isDot ? 8 : 0)
                height: root.settings.pillHeight

                Rectangle {
                    id: pill

                    anchors.centerIn: parent
                    height: slot.isDot ? root.settings.dotSize : root.settings.pillHeight
                    width: slot.isDot ? root.settings.dotSize
                        : Math.max(height, content.implicitWidth + (slot.focused ? 22 : 16))
                    radius: height / 2
                    color: slot.focused ? root.settings.focusedColor
                        : slot.populated ? root.settings.populatedColor : root.settings.emptyColor

                    Behavior on width {
                        NumberAnimation {
                            duration: 280
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.3
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }

                    // State layer
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: slot.focused ? root.settings.focusedTextColor : root.settings.textColor
                        opacity: hit.pressed ? 0.22 : hit.containsMouse ? 0.16 : 0
                    }

                    Row {
                        id: content

                        visible: !slot.isDot
                        anchors.centerIn: parent
                        spacing: 6

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: slot.label
                            color: slot.focused ? root.settings.focusedTextColor : root.settings.textColor
                            font.pixelSize: 13
                            font.weight: Font.ExtraBold
                        }

                        Repeater {
                            model: slot.icons

                            delegate: Image {
                                required property var modelData

                                anchors.verticalCenter: parent.verticalCenter
                                width: root.settings.iconSize
                                height: root.settings.iconSize
                                source: modelData.source
                                sourceSize.width: root.settings.iconSize * 2
                                sourceSize.height: root.settings.iconSize * 2
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true

                                // The shadow, only for the workspace you're on
                                layer.enabled: slot.focused && root.settings.iconShadowOpacity > 0
                                layer.effect: MultiEffect {
                                    shadowEnabled: true
                                    shadowColor: "#000000"
                                    shadowOpacity: root.settings.iconShadowOpacity
                                    shadowBlur: root.settings.iconShadowBlur
                                    shadowVerticalOffset: root.settings.iconShadowOffset
                                    blurMax: 8
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: hit

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: glaze.activateWorkspace(slot.wsName)
                }
            }
        }
    }
}
