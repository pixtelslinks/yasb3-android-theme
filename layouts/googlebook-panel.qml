// %USERPROFILE%\.config\yasb\layouts\googlebook-panel.qml
//
// A GNOME-style top panel with Googlebook styling: full width, no fill of its own, only a soft scrim that fades from the top edge so the
// date and icons stay readable over any wallpaper. While a window is maximized the bar turns into a solid strip,
// so it reads as part of the app below it.
//
// Right-clicking the bar opens a menu of its own, below, with filled icons. YASB's menu can only draw the theme's
// icon font, which is outlined. Delete the `contextMenu` property to go back to YASB's menu, which also has
// auto-hide and a screenshot of the bar.
import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common

Bar {
    id: bar

    // Black in dark mode. In light mode the text is dark, so the scrim is white.
    readonly property color scrim: dark ? "#000000" : "#FFFFFF"
    // How dark the scrim is at the top edge, 0 to 1
    readonly property real scrimStrength: 0.7

    // Blur behind the status bar itself. The bar is a see-through gradient, so blurring it would frost the whole strip.
    // Popups are blurred either way, because of `backdrop: true` in config.yaml.
    readonly property bool blurBar: false
    // Blur behind this bar's right-click menu. Off, the menu is solid. The blur has been drawn far bigger than the menu on
    // some setups (a mismatch somewhere between YASB's blur and this menu), and a solid menu never has that problem.
    readonly property bool blurMenu: false
    // The bar menu that's open, if any. YASB makes a new menu for every right-click and never closes the old one, so
    // each menu closes the one before it.
    property var currentMenu: null

    // Concave "devil" corners hanging from the bottom-left and bottom-right of the opaque bar into a maximized window
    readonly property real devilCornerRadius: 16
    property real devilCornerOpacity: bar.hasMaximizedWindow ? 1 : 0

    Behavior on devilCornerOpacity {
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutCubic
        }
    }

    Component.onDestruction: {
        leftDevilCorner.hide()
        rightDevilCorner.hide()
    }

    radius: 0
    border.width: 0
    padding: 10
    spacing: 4

    // Where the bar's own blur goes: the whole bar, or one pixel in a corner, which nobody can see
    backdropShapes: blurBar ? [{ x: 0, y: 0, width: width, height: height, radius: radius }]
        : [{ x: 0, y: 0, width: 1, height: 1, radius: 0 }]

    gradient: Gradient {
        GradientStop {
            position: 0.0
            color: bar.hasMaximizedWindow ? bar.theme.colors.background : Qt.alpha(bar.scrim, bar.scrimStrength)

            Behavior on color {
                ColorAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }
        }

        GradientStop {
            position: 1.0
            color: bar.hasMaximizedWindow ? bar.theme.colors.background : Qt.alpha(bar.scrim, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // The right-click menu. YASB creates it with the bar, the click position and the screen's rectangle.
    contextMenu: Component {
        BackdropPopup {
            id: menu

            required property var bar
            required property var position
            required property var area

            // 0 while closed, 1 while open; the surface fades and grows with it
            property real reveal: 0

            // Material Symbols Rounded codepoints. They are the same in the Filled build, which is what this names.
            readonly property string iconFamily: "Material Symbols Rounded Filled"
            readonly property string iconTaskManager: "\ue322"   // memory
            readonly property string iconScreenshot: "\ue412"    // photo_camera
            readonly property string iconFolder: "\ue2c8"        // folder_open
            readonly property string iconReload: "\ue5d5"        // refresh
            readonly property string iconExit: "\ue8ac"          // power_settings_new

            // What each entry runs. `yasbc` has to be on your PATH, as it is after installing YASB.
            readonly property var entries: [
                { glyph: iconTaskManager, text: "Task Manager", action: "taskManager" },
                { glyph: iconScreenshot, text: "Screenshot", action: "screenshot" },
                { glyph: iconFolder, text: "Open config folder", action: "folder" },
                { kind: "separator" },
                { glyph: iconReload, text: "Reload YASB", action: "reload" },
                { glyph: iconExit, text: "Exit YASB", action: "exit" }
            ]

            function run(action) {
                switch (action) {
                case "taskManager":
                    taskManager.start()
                    break
                case "screenshot":
                    screenshot.run()
                    break
                case "folder":
                    folder.run()
                    break
                case "reload":
                    reloader.run()
                    break
                case "exit":
                    quitter.run()
                    break
                }
                close()
            }

            width: 248
            height: column.implicitHeight + 16
            anchor: bar
            theme: bar.theme
            font.family: bar.theme.menu.font.family
            font.pixelSize: 14
            font.weight: Font.Bold
            // Blur only when the layout allows it, and then only behind a shape that isn't scaled by the opening animation
            readonly property bool blur: bar.blurMenu === true
            backdropItem: blur ? blurShape : null

            enter: NumberAnimation {
                target: menu
                property: "reveal"
                to: 1
                duration: menu.bar.theme.menu.openDuration + 100
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1, 1]
            }
            exit: NumberAnimation {
                target: menu
                property: "reveal"
                to: 0
                duration: 140
                easing.type: Easing.InCubic
            }

            // Wait a moment after it closes, so a command that's just been started isn't cut off, then free it
            // When it opened, so the checks below leave it alone while it's still taking focus
            property real openedAt: 0

            onVisibleChanged: {
                if (visible) {
                    openedAt = Date.now()
                } else {
                    reveal = 0
                    cleanup.restart()
                    if (bar.currentMenu === menu)
                        bar.currentMenu = null
                }
            }

            // Closes this menu at once, for the next one to take its place
            function dismiss() {
                hide()
            }

            // Under the bar at the click, or above a bar at the bottom, and inside the screen. These are set as the
            // menu is made, so it never starts out somewhere else.
            x: Math.round(Math.max(area.x + 8, Math.min(area.x + area.width - width - 8, position.x - width / 2)))
            y: Math.round(bar.edge === "bottom" ? bar.mapToGlobal(0, 0).y - height - 6
                : bar.mapToGlobal(0, bar.height).y + 6)

            // Only one menu at a time: a new one closes the one still open. Right-clicking the bar again doesn't close
            // a menu by itself, so without this they pile up.
            Component.onCompleted: {
                const previous = bar.currentMenu
                if (previous) {
                    try {
                        previous.dismiss()
                    } catch (error) {
                        // It was already freed
                    }
                }
                bar.currentMenu = menu
                // A moment later, once its size has settled
                Qt.callLater(open)
            }

            Component.onDestruction: {
                if (bar.currentMenu === menu)
                    bar.currentMenu = null
            }

            // YASB closes the menu when you press outside it or on the bar, but pressing the bar can leave it open and no
            // longer in focus, and from then on clicking elsewhere doesn't close it. So the menu closes itself when it
            // stops being the active window.
            Connections {
                target: menu.window

                function onActiveChanged() {
                    if (menu.visible && !menu.closing && menu.window && !menu.window.active
                            && Date.now() - menu.openedAt > 400)
                        menu.close()
                }
            }

            // The same check, every so often, in case the change in focus came at a moment the signal was missed
            Timer {
                interval: 300
                repeat: true
                running: menu.visible && !menu.closing
                onTriggered: {
                    if (menu.window && !menu.window.active && Date.now() - menu.openedAt > 600)
                        menu.close()
                }
            }

            Timer {
                id: cleanup

                interval: 1500
                onTriggered: menu.destroy()
            }

            Process {
                id: taskManager

                command: "taskmgr.exe"
            }

            // Windows' Snipping Tool, to capture a region
            Process {
                id: screenshot

                command: "start ms-screenclip:"
            }

            Process {
                id: folder

                command: "yasbc config-dir"
            }

            Process {
                id: reloader

                command: "yasbc reload"
            }

            Process {
                id: quitter

                command: "yasbc stop"
            }

            // Where the blur goes: the shape of the menu, without the opening animation's scale
            Rectangle {
                id: blurShape

                anchors.fill: parent
                radius: 22
                color: "transparent"
                opacity: menu.reveal
            }

            Rectangle {
                id: surface

                anchors.fill: parent
                radius: 22
                // See-through only when there's blur behind it
                color: menu.blur ? menu.bar.theme.popup.background
                    : Qt.rgba(menu.bar.theme.popup.background.r, menu.bar.theme.popup.background.g,
                        menu.bar.theme.popup.background.b, 1)
                // No outline, as on the other popups
                border.width: 0
                border.color: menu.bar.theme.menu.border
                opacity: menu.reveal
                scale: 0.94 + 0.06 * menu.reveal
                transformOrigin: menu.bar.edge === "bottom" ? Item.Bottom : Item.Top

                Column {
                    id: column

                    x: 8
                    y: 8
                    width: parent.width - 16

                    Repeater {
                        model: menu.entries

                        delegate: Item {
                            id: entry

                            required property var modelData

                            width: column.width
                            height: modelData.kind === "separator" ? 9 : 44

                            Rectangle {
                                visible: entry.modelData.kind === "separator"
                                anchors.centerIn: parent
                                width: parent.width - 24
                                height: 1
                                color: menu.bar.theme.colors.divider
                            }

                            Item {
                                visible: entry.modelData.kind !== "separator"
                                anchors.fill: parent

                                // State layer
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 16
                                    color: menu.bar.theme.colors.text
                                    opacity: hit.pressed ? 0.20 : hit.containsMouse ? 0.12 : 0

                                    Behavior on opacity {
                                        NumberAnimation { duration: 100 }
                                    }
                                }

                                Label {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    text: entry.modelData.glyph !== undefined ? entry.modelData.glyph : ""
                                    color: menu.bar.theme.colors.text
                                    font.family: menu.iconFamily
                                    font.pixelSize: 22
                                }

                                Label {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 48
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.modelData.text !== undefined ? entry.modelData.text : ""
                                    elide: Text.ElideRight
                                    color: menu.bar.theme.colors.text
                                }

                                MouseArea {
                                    id: hit

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: menu.run(entry.modelData.action)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component DevilCorner: PopupWindow {
        id: cornerWin

        property bool rightSide: false
        readonly property real r: bar.devilCornerRadius

        transientParent: bar.Window.window
        visible: bar.devilCornerOpacity > 0 && !bar.vertical && bar.edge === "top"
            && bar.Window.window !== null && bar.Window.window.visible && bar.Window.window.opacity > 0
        x: bar.Window.window ? (rightSide ? bar.Window.window.x + bar.width - r : bar.Window.window.x) : 0
        y: bar.Window.window ? bar.Window.window.y + bar.height : 0
        width: r
        height: r
        color: "transparent"
        flags: Qt.Tool | Qt.FramelessWindowHint
            | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput

        Shape {
            anchors.fill: parent
            opacity: bar.devilCornerOpacity * (bar.Window.window ? bar.Window.window.opacity : 0)
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: bar.theme.colors.background

                startX: 0
                startY: 0

                PathLine {
                    x: cornerWin.r
                    y: 0
                }
                PathLine {
                    x: cornerWin.rightSide ? cornerWin.r : cornerWin.r
                    y: cornerWin.rightSide ? cornerWin.r : 0
                }
                PathArc {
                    x: 0
                    y: cornerWin.rightSide ? 0 : cornerWin.r
                    radiusX: cornerWin.r
                    radiusY: cornerWin.r
                    direction: PathArc.Counterclockwise
                }
                PathLine {
                    x: 0
                    y: 0
                }
            }
        }
    }

    DevilCorner {
        id: leftDevilCorner
        rightSide: false
    }

    DevilCorner {
        id: rightDevilCorner
        rightSide: true
    }
}
