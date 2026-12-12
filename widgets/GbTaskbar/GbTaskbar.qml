// %USERPROFILE%\.config\yasb\widgets\GbTaskbar\GbTaskbar.qml
//
// Pinned and open apps, as on Googlebook's taskbar. An app that's open has a short line on the edge of the screen above
// its icon (below it, on a bottom bar), which grows and takes the accent color while its window is in front. Pinned
// apps come first, then a divider, then the apps that are open but not pinned.
//
//   Left click     start the app, bring its window to the front, or minimize it when it already is.
//                  With several windows, each click moves on to the next one.
//   Middle click   start another copy of the app.
//   Right click    a menu: the app's own items (new window, profiles, folders), pin or unpin, close.
//   Hover          a preview of each open window, live. Click one to go to it, or its X to close it.
//   Drag           a pinned app, to put it somewhere else among the pinned apps. An app that's open but not pinned can be
//                  dragged onto the pinned ones, which pins it there. Apps that aren't pinned stay in the order they
//                  opened.
//
// Icons are the icons of the windows, not of the app's program, so a game that runs in Java shows its own icon rather
// than Java's. Everything you'd want to change is in `component Settings`.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    // ---- Building blocks ---------------------------------------------------------------------------------------

    // A glyph of the icon font
    component Glyph: Label {
        property string family
        property real size: 18

        font.family: family
        font.pixelSize: size
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // A small round button
    component IconButton: Item {
        id: button

        required property Theme theme
        property string family
        property string icon
        property real size: 28
        signal clicked

        implicitWidth: size
        implicitHeight: size

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: button.theme.colors.text
            opacity: hit.pressed ? 0.16 : hit.containsMouse ? 0.12 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        Glyph {
            anchors.centerIn: parent
            family: button.family
            size: 16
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

    // One row of the context menu
    component MenuRow: Item {
        id: item

        required property Theme theme
        property string family
        property string glyph
        property string image
        property string emoji
        property string text
        signal triggered

        implicitHeight: 44
        opacity: enabled ? 1 : 0.45

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: item.theme.colors.text
            opacity: hit.pressed ? 0.12 : hit.containsMouse ? 0.08 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        // The icon: an image, an emoji, or a glyph of the icon font
        Item {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24

            Image {
                visible: item.image !== ""
                anchors.fill: parent
                source: item.image
                sourceSize.width: 48
                sourceSize.height: 48
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }

            Label {
                visible: item.image === "" && item.emoji !== ""
                anchors.centerIn: parent
                text: item.emoji
                font.pixelSize: 18
            }

            Glyph {
                visible: item.image === "" && item.emoji === ""
                anchors.centerIn: parent
                family: item.family
                size: 22
                text: item.glyph
                color: item.theme.colors.text
            }
        }

        Label {
            anchors.left: parent.left
            anchors.leftMargin: 48
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: item.text
            elide: Text.ElideRight
            color: item.theme.colors.text
            font.pixelSize: 14
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: item.triggered()
        }
    }

    // One window in the hover preview: its icon and title, an X, and the window itself, live
    component WindowCard: Item {
        id: card

        required property Theme theme
        property string family
        property string closeIcon
        required property int hwnd
        property string title
        property string icon
        property bool active: false
        property int thumbWidth: 220
        property int thumbHeight: 124
        signal activated
        signal closeRequested
        signal hoverChanged(bool over)

        implicitWidth: thumbWidth + 24
        implicitHeight: 12 + 28 + 8 + thumbHeight + 12

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: card.active ? Qt.alpha(card.theme.colors.accent, 0.20) : card.theme.colors.control
            border.width: card.active ? 2 : 0
            border.color: card.theme.colors.accent

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: card.theme.colors.text
                opacity: bodyHit.pressed ? 0.10 : bodyHit.containsMouse ? 0.06 : 0
            }
        }

        MouseArea {
            id: bodyHit

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    card.closeRequested()
                else
                    card.activated()
            }
            onContainsMouseChanged: card.hoverChanged(containsMouse)
        }

        Item {
            x: 12
            y: 12
            width: parent.width - 24
            height: 28

            Image {
                id: windowIcon

                visible: card.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: card.icon
                sourceSize.width: 36
                sourceSize.height: 36
                asynchronous: true
                smooth: true
            }

            Label {
                anchors.left: windowIcon.visible ? windowIcon.right : parent.left
                anchors.leftMargin: windowIcon.visible ? 8 : 0
                anchors.right: closeButton.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: card.title
                elide: Text.ElideRight
                color: card.theme.colors.text
                font.pixelSize: 13
                font.weight: Font.ExtraBold
            }

            IconButton {
                id: closeButton

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: card.theme
                family: card.family
                icon: card.closeIcon
                onClicked: card.closeRequested()
            }
        }

        // Windows draws the thumbnail itself, over everything else in this area
        Item {
            x: 12
            y: 12 + 28 + 8
            width: card.thumbWidth
            height: card.thumbHeight

            WindowThumbnail {
                id: thumbnail

                readonly property real aspect: sourceWidth > 0 && sourceHeight > 0
                    ? sourceWidth / sourceHeight : card.thumbWidth / card.thumbHeight

                anchors.centerIn: parent
                hwnd: card.hwnd
                width: aspect >= card.thumbWidth / card.thumbHeight ? card.thumbWidth : card.thumbHeight * aspect
                height: aspect >= card.thumbWidth / card.thumbHeight ? card.thumbWidth / aspect : card.thumbHeight
            }
        }
    }

    // ---- Options -----------------------------------------------------------------------------------------------

    component Settings: QtObject {
        required property Theme theme

        // The icon font, for the menu and the preview. Every icon below is a codepoint of it.
        property string iconFamily: "Material Symbols Rounded Filled"

        // A blurred shadow under everything in the widget, so it stays readable over any wallpaper.
        // Opacity 0 turns it off. Blur is 0 to 1 (about 16 pixels at 1). Offset is in pixels: positive moves the
        // shadow down, negative up. The app icons are solid, so this one has the widest blur.
        property real shadowOpacity: 0.55
        property real shadowBlur: 1.0
        property real shadowOffset: 0

        // Material Symbols Rounded codepoints. They are the same in the Filled build, which is what `iconFamily` names.
        property string iconClose: "\ue5cd"         // close
        property string iconEndTask: "\ue5c9"      // cancel
        property string iconNew: "\ue145"           // add
        property string iconPin: "\uf10d"           // push_pin
        property string iconUnpin: "\ue6f9"         // keep_off
        property string iconBin: "\ue872"           // delete

        property int buttonSize: 34
        property int iconSize: 20
        property real buttonRadius: 11
        property int spacing: 4

        // true: only the windows on this bar's screen
        property bool currentScreenOnly: false
        // Process names to leave out, such as ["SearchHost.exe"]
        property var ignoreProcesses: []
        // true: windows that can't be minimized are left out, which hides some dialogs. It also hides many games,
        // Unity ones among them, because their windows can't be minimized. So it's off. If dialogs show up as
        // buttons, turn it on, or leave a dialog out with `ignoreClasses` or `ignoreTitles` in the service below.
        property bool strictFiltering: false
        // true: an app shows the icon of its window, as Windows' taskbar does. false: the icon of its program.
        property bool useWindowIcons: true

        // The line on an open app: half of it is on the edge of the screen. Its size is the whole line.
        property real indicatorHeight: 8
        property real indicatorWidth: 10
        property real indicatorActiveWidth: 22
        property color indicatorColor: theme.colors.textTertiary
        property color indicatorActiveColor: theme.colors.accent
        property color attentionColor: theme.colors.warning
        property color dividerColor: theme.colors.divider
        property color hoverColor: theme.colors.hover

        // Dragging to reorder
        property bool dragToReorder: true
        // How far the pointer moves, in pixels, before a press becomes a drag and not a click
        property int dragThreshold: 8
        // true: dragging an app that's open but not pinned onto the pinned ones pins it
        property bool dragToPin: true
        // The line that shows where the dragged app will land
        property color dragMarkerColor: theme.colors.accent

        // The hover preview
        property int previewDelay: 350
        property int previewColumns: 4
        property int previewThumbWidth: 220
        property int previewThumbHeight: 124
        // true: while the pointer is on a window's preview, the desktop fades to show only that window
        property bool peekOnHover: false

        // The context menu
        property int menuWidth: 268
        property color popupColor: theme.popup.background
        // The hover preview is a plain window with no blur behind it, so it can't be see-through like the popups:
        // the popup color, made solid
        property color previewColor: Qt.rgba(theme.popup.background.r, theme.popup.background.g,
            theme.popup.background.b, 1)
        property color popupBorderColor: theme.popup.border
        property real popupGap: theme.popup.gap
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    // ---- The list of apps --------------------------------------------------------------------------------------

    // YASB replaces the whole `tasks.apps` list on every change, including each time an icon finishes loading. Building
    // the buttons straight from it would rebuild every button every time, so the buttons are built from a stable list
    // of app ids instead, and each one reads its own live data from `tasks.apps`. The same goes for the windows in the
    // preview.
    ListModel {
        id: order
    }

    ListModel {
        id: previewOrder
    }

    function indexOfApp(appId, list) {
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === appId)
                return i
        }
        return -1
    }

    function windowByHandle(hwnd, list) {
        for (let i = 0; i < list.length; i++) {
            const windows = list[i].windows
            for (let j = 0; j < windows.length; j++) {
                if (windows[j].hwnd === hwnd)
                    return windows[j]
            }
        }
        return null
    }

    // Brings a ListModel in line with a list of keys by removing, moving and inserting rows, never by rebuilding them
    function reconcile(model, field, keys) {
        for (let i = model.count - 1; i >= 0; i--) {
            if (keys.indexOf(model.get(i)[field]) < 0)
                model.remove(i)
        }
        for (let i = 0; i < keys.length; i++) {
            if (i < model.count && model.get(i)[field] === keys[i])
                continue
            let found = -1
            for (let j = i + 1; j < model.count; j++) {
                if (model.get(j)[field] === keys[i]) {
                    found = j
                    break
                }
            }
            if (found >= 0) {
                model.move(found, i, 1)
            } else {
                const row = {}
                row[field] = keys[i]
                model.insert(i, row)
            }
        }
    }

    function syncAll() {
        const apps = tasks.apps
        reconcile(order, "appId", apps.map(a => a.id))
        const i = indexOfApp(previewAppId, apps)
        reconcile(previewOrder, "hwnd", i >= 0 ? apps[i].windows.map(w => w.hwnd) : [])
        if (panel.visible && previewOrder.count === 0)
            closePreview()
    }

    // ---- Icons -------------------------------------------------------------------------------------------------

    // The icon of the app's window in front, else of its first window, else of the app itself
    function iconFor(app) {
        if (app === null)
            return ""
        const windows = app.windows
        if (settings.useWindowIcons && windows.length > 0) {
            for (let i = 0; i < windows.length; i++) {
                if (windows[i].active && windows[i].icon !== "")
                    return windows[i].icon
            }
            for (let i = 0; i < windows.length; i++) {
                if (windows[i].icon !== "")
                    return windows[i].icon
            }
        }
        return app.icon
    }

    // ---- Clicks ------------------------------------------------------------------------------------------------

    function activateApp(app) {
        if (!app)
            return
        closePreview()
        const w = app.windows
        if (w.length === 0) {
            tasks.launch(app.id)
            return
        }
        if (w.length === 1) {
            tasks.activate(w[0].hwnd)
            return
        }
        let current = -1
        for (let i = 0; i < w.length; i++) {
            if (w[i].active) {
                current = i
                break
            }
        }
        tasks.activate(w[(current + 1) % w.length].hwnd)
    }

    // ---- The hover preview -------------------------------------------------------------------------------------

    // ---- Dragging ----------------------------------------------------------------------------------------------

    // The app being dragged, where the pointer is along the widget, where the app would land among the pinned apps,
    // whether dropping it there does anything, and where the marker goes
    property string dragAppId: ""
    property real dragX: 0
    property int dragTarget: -1
    property bool dragValid: false
    property real markerX: 0
    readonly property var dragApp: {
        const i = indexOfApp(dragAppId, tasks.apps)
        return i >= 0 ? tasks.apps[i] : null
    }

    // The buttons of the pinned apps, left to right, without the one that's being dragged
    function otherPinnedSlots() {
        const slots = []
        for (let i = 0; i < appRepeater.count; i++) {
            const d = appRepeater.itemAt(i)
            if (d !== null && d.app !== null && d.app.pinned && d.appId !== dragAppId)
                slots.push(d)
        }
        return slots
    }

    function startDrag(appId) {
        dragAppId = appId
        // No preview while dragging
        iconHovered = false
        openTimer.stop()
        closePreview()
    }

    function dragTo(x) {
        dragX = x
        const others = otherPinnedSlots()
        // It lands after every other pinned app whose middle the pointer has passed
        let target = 0
        for (let i = 0; i < others.length; i++) {
            if (x > (others[i].buttonLeft + others[i].buttonRight) / 2)
                target++
        }
        dragTarget = target
        if (others.length === 0)
            markerX = 0
        else if (target < others.length)
            markerX = others[target].buttonLeft - settings.spacing / 2
        else
            markerX = others[others.length - 1].buttonRight + settings.spacing / 2

        // A pinned app can go anywhere among the pinned ones. One that isn't pinned yet is pinned only by dropping it on
        // them, not past them.
        const app = dragApp
        if (app !== null && app.pinned)
            dragValid = true
        else if (!settings.dragToPin)
            dragValid = false
        else if (others.length === 0)
            dragValid = x < settings.buttonSize
        else
            dragValid = x <= others[others.length - 1].buttonRight + settings.buttonSize / 2
    }

    function cancelDrag() {
        dragAppId = ""
        dragTarget = -1
        dragValid = false
    }

    function dropDrag() {
        const id = dragAppId
        const target = dragTarget
        const valid = dragValid
        cancelDrag()
        if (!valid || target < 0)
            return
        const i = indexOfApp(id, tasks.apps)
        if (i < 0)
            return
        if (tasks.apps[i].pinned)
            tasks.move(id, target)
        else if (settings.dragToPin)
            tasks.pin(id, target)
    }

    // ---- The hover preview -------------------------------------------------------------------------------------

    property string hoverAppId: ""
    property Item hoverItem: null
    property bool iconHovered: false
    property string previewAppId: ""
    property int peekTarget: 0

    function hoverEnter(item, appId) {
        if (dragAppId !== "")
            return
        iconHovered = true
        hoverItem = item
        hoverAppId = appId
        closeTimer.stop()
        // Moving between icons while the preview is open switches it at once
        if (panel.visible && panel.shown > 0)
            showPreview(item, appId)
        else
            openTimer.restart()
    }

    function hoverLeave() {
        iconHovered = false
        openTimer.stop()
        closeTimer.restart()
    }

    function showPreview(item, appId) {
        if (menu.visible)
            return
        const i = indexOfApp(appId, tasks.apps)
        if (i < 0 || tasks.apps[i].windows.length === 0) {
            closePreview()
            return
        }
        previewAppId = appId
        syncAll()
        closeTimer.stop()

        // The bar's window spans the screen, so its edges are the screen's
        const window = root.Window.window
        const center = item.mapToGlobal(item.width / 2, 0).x
        const left = window.x + 8
        const right = window.x + window.width - panel.width - 8
        panel.x = Math.round(Math.max(left, Math.min(right, center - panel.width / 2)))
        const barEdge = root.mapToGlobal(0, 0).y
        panel.y = Math.round(bar.edge === "bottom" ? barEdge - panel.height - settings.popupGap
            : root.mapToGlobal(0, root.height).y + settings.popupGap)
        panel.show()
        reveal.to = 1
        reveal.restart()
    }

    function closePreview() {
        openTimer.stop()
        peekTimer.stop()
        endPeek()
        if (panel.visible) {
            reveal.to = 0
            reveal.restart()
        }
    }

    function peekWindow(hwnd) {
        peekTarget = hwnd
        if (settings.peekOnHover && tasks.peekAvailable)
            peekTimer.restart()
    }

    function endPeek() {
        peekTimer.stop()
        if (peekTarget !== 0) {
            peekTarget = 0
            tasks.peek(0, [])
        }
    }

    // ---- The context menu --------------------------------------------------------------------------------------

    property string menuAppId: ""
    property var menuEntries: []

    function buildMenu(app) {
        const jumps = tasks.jumpList(app.id)
        const entries = []
        const title = jumps.name !== "" ? jumps.name : app.windows.length > 0 ? app.windows[0].title : "App"
        entries.push({ kind: "header", text: title, image: iconFor(app) })

        const items = jumps.items
        for (let i = 0; i < items.length; i++) {
            const item = items[i]
            if (item.kind === "recycleBin") {
                entries.push({ kind: "item", glyph: settings.iconBin, text: "Empty Recycle Bin", action: "emptyBin",
                    enabled: item.items > 0 })
            } else {
                entries.push({ kind: "item", image: item.icon, emoji: item.iconText, glyph: "", text: item.text,
                    action: "launch", target: item.target, arguments: item.arguments, enabled: true })
            }
        }
        if (entries.length > 1)
            entries.push({ kind: "separator" })

        entries.push({ kind: "item", glyph: settings.iconNew, text: app.windows.length > 0 ? "New window" : "Open",
            action: "launchApp", enabled: true })
        if (app.id.indexOf("window:") !== 0 && (app.pinned || app.windows.length > 0)) {
            entries.push({ kind: "item", glyph: app.pinned ? settings.iconUnpin : settings.iconPin,
                text: app.pinned ? "Unpin from taskbar" : "Pin to taskbar", action: app.pinned ? "unpin" : "pin",
                enabled: true })
        }
        if (app.windows.length > 0) {
            entries.push({ kind: "item", glyph: settings.iconClose,
                text: app.windows.length > 1 ? "Close all windows" : "Close window", action: "close", enabled: true })
        }
        // Not for File Explorer, whose process is also the desktop and the taskbar
        if (endableHandles(app.windows).length > 0) {
            entries.push({ kind: "item", glyph: settings.iconEndTask, text: "End task", action: "endTask",
                enabled: true })
        }
        return entries
    }

    // The windows whose programs can be ended. File Explorer's are left out, because ending it ends the desktop.
    function endableHandles(windows) {
        const handles = []
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].process.toLowerCase() !== "explorer.exe")
                handles.push(windows[i].hwnd)
        }
        return handles
    }

    // Ends the programs that own these windows, like Task Manager's End task. Windows' own taskbar asks them to close
    // first; this doesn't, so unsaved work is lost.
    function endTasks(handles) {
        const script = "$code = '[DllImport(\"user32.dll\")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);'; "
            + "Add-Type -Namespace Yasb -Name Win -MemberDefinition $code; "
            + "foreach ($h in " + handles.join(",") + ") { $p = [uint32]0; "
            + "[void][Yasb.Win]::GetWindowThreadProcessId([IntPtr]$h, [ref]$p); "
            + "if ($p -gt 0) { Stop-Process -Id $p -Force -ErrorAction SilentlyContinue } }"
        endTask.command = ["powershell.exe", "-NoProfile", "-WindowStyle", "Hidden", "-Command", script]
        endTask.run()
    }

    function openMenu(item, app) {
        closePreview()
        menuAppId = app.id
        menuEntries = buildMenu(app)

        // The bar's window spans the screen, so its edges are the screen's
        const window = root.Window.window
        const center = item.mapToGlobal(item.width / 2, 0).x
        const left = window.x + 8
        const right = window.x + window.width - menu.width - 8
        menu.x = Math.round(Math.max(left, Math.min(right, center - menu.width / 2)))
        menu.y = Math.round(bar.edge === "bottom" ? root.mapToGlobal(0, 0).y - menu.height - settings.popupGap
            : root.mapToGlobal(0, root.height).y + settings.popupGap)
        menu.open()
    }

    function runMenuAction(entry) {
        const i = indexOfApp(menuAppId, tasks.apps)
        const windows = i >= 0 ? tasks.apps[i].windows : []
        switch (entry.action) {
        case "launch":
            tasks.launch(entry.target, entry.arguments)
            break
        case "launchApp":
            tasks.launch(menuAppId)
            break
        case "pin":
            tasks.pin(menuAppId)
            break
        case "unpin":
            tasks.unpin(menuAppId)
            break
        case "close":
            for (let k = 0; k < windows.length; k++)
                tasks.close(windows[k].hwnd)
            break
        case "endTask":
            endTasks(endableHandles(windows))
            break
        case "emptyBin":
            tasks.emptyRecycleBin()
            break
        }
        menu.close()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: settings.buttonSize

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

    // The popups are separate windows, so hide them when the widget is destroyed
    Component.onDestruction: {
        endPeek()
        panel.hide()
        menu.hide()
    }

    // ---- Services and timers -----------------------------------------------------------------------------------

    TaskbarApps {
        id: tasks

        screenName: root.settings.currentScreenOnly ? root.bar.screenName : ""
        ignoreProcesses: root.settings.ignoreProcesses
        strictFiltering: root.settings.strictFiltering
    }

    // Ends the programs that own some windows. The command is made when it's needed.
    Process {
        id: endTask
    }

    // Waits for a burst of changes to end, then updates the buttons once
    Timer {
        id: settle

        interval: 60
        onTriggered: root.syncAll()
    }

    Connections {
        target: tasks

        function onAppsChanged() {
            settle.restart()
        }
    }

    Component.onCompleted: settle.restart()

    Timer {
        id: openTimer

        interval: root.settings.previewDelay
        onTriggered: {
            if (root.iconHovered)
                root.showPreview(root.hoverItem, root.hoverAppId)
        }
    }

    // The preview stays while the pointer is on the icon or on the preview
    Timer {
        id: closeTimer

        interval: 280
        onTriggered: {
            if (!root.iconHovered && !panelHover.hovered)
                root.closePreview()
        }
    }

    Timer {
        id: peekTimer

        interval: 250
        onTriggered: {
            if (root.peekTarget !== 0)
                tasks.peek(root.peekTarget, [panel, root.Window.window])
        }
    }

    // ---- The buttons -------------------------------------------------------------------------------------------

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        // As tall as the bar, so the lines on its edge are inside this row's shadow layer
        height: root.height
        spacing: root.settings.spacing

        // First shadow pass. The widget as a whole gets a second one, which together make the shadow strong enough to
        // see on thin shapes.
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
            id: appRepeater

            model: order

            delegate: Item {
                id: slot

                required property string appId

                // This app's live data, or null for a moment after it closes
                readonly property int position: root.indexOfApp(appId, tasks.apps)
                readonly property var app: position >= 0 ? tasks.apps[position] : null
                readonly property var windows: app ? app.windows : []
                readonly property bool isOpen: windows.length > 0
                readonly property bool isActive: windows.some(w => w.active)
                readonly property bool needsAttention: windows.some(w => w.flashing)
                // The first app that isn't pinned gets a divider before it
                readonly property bool startsUnpinned: app !== null && !app.pinned && position > 0
                    && tasks.apps[position - 1].pinned
                // Where its button is along the widget, for dragging
                readonly property real buttonLeft: slot.x + button.x
                readonly property real buttonRight: slot.x + button.x + button.width
                readonly property bool dragged: root.dragAppId === appId

                anchors.verticalCenter: parent.verticalCenter
                visible: app !== null
                width: app === null ? 0 : (startsUnpinned ? 1 + root.settings.spacing : 0) + root.settings.buttonSize
                height: root.settings.buttonSize

                Rectangle {
                    visible: slot.startsUnpinned
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 16
                    color: root.settings.dividerColor
                }

                Item {
                    id: button

                    x: slot.startsUnpinned ? 1 + root.settings.spacing : 0
                    width: root.settings.buttonSize
                    height: root.settings.buttonSize

                    // Only a hover and press highlight. Which window is in front is the line's job.
                    Rectangle {
                        anchors.fill: parent
                        radius: root.settings.buttonRadius
                        color: root.theme.colors.text
                        opacity: hit.pressed ? 0.22 : hit.containsMouse ? 0.16 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: 100 }
                        }
                    }

                    Image {
                        anchors.centerIn: parent
                        width: root.settings.iconSize
                        height: root.settings.iconSize
                        source: root.iconFor(slot.app)
                        sourceSize.width: root.settings.iconSize * 2
                        sourceSize.height: root.settings.iconSize * 2
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                        scale: hit.pressed ? 0.86 : hit.containsMouse ? 1.1 : 1
                        // Faded while it's being dragged: the copy under the pointer is the one in motion
                        opacity: slot.dragged ? 0.3 : 1

                        // A spring, so icons bounce a little when you point at them
                        Behavior on scale {
                            SpringAnimation {
                                spring: 4
                                damping: 0.3
                            }
                        }
                    }

                    MouseArea {
                        id: hit

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        property real pressX: 0
                        // Set when a drag ends, so that letting go isn't also taken as a click
                        property bool wasDragged: false

                        cursorShape: root.dragAppId !== "" ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        onPressed: mouse => {
                            pressX = mouse.x
                            wasDragged = false
                        }
                        onPositionChanged: mouse => {
                            if (!root.settings.dragToReorder || !pressed || mouse.buttons !== Qt.LeftButton)
                                return
                            // An app that can't be dropped anywhere isn't picked up
                            if (root.dragAppId === "" && Math.abs(mouse.x - pressX) > root.settings.dragThreshold
                                    && slot.app !== null && (slot.app.pinned || root.settings.dragToPin))
                                root.startDrag(slot.appId)
                            if (root.dragAppId === slot.appId)
                                root.dragTo(hit.mapToItem(root, mouse.x, mouse.y).x)
                        }
                        onReleased: {
                            if (root.dragAppId === slot.appId) {
                                wasDragged = true
                                root.dropDrag()
                            }
                        }
                        onCanceled: root.cancelDrag()
                        onContainsMouseChanged: {
                            if (containsMouse && slot.isOpen)
                                root.hoverEnter(button, slot.appId)
                            else
                                root.hoverLeave()
                        }
                        onClicked: mouse => {
                            if (wasDragged) {
                                wasDragged = false
                                return
                            }
                            if (mouse.button === Qt.RightButton)
                                root.openMenu(button, slot.app)
                            else if (mouse.button === Qt.MiddleButton)
                                tasks.launch(slot.appId)
                            else
                                root.activateApp(slot.app)
                        }
                    }
                }

                // The line on an open app. It's centered on the screen's edge, so half of it is off the screen and
                // only the other half shows. The icon stays centered in the bar because of it.
                Rectangle {
                    id: indicator

                    visible: slot.isOpen
                    x: button.x + (button.width - width) / 2
                    y: root.bar.edge === "bottom"
                        ? slot.height + (root.height - slot.height) / 2 - height / 2
                        : -(root.height - slot.height) / 2 - height / 2
                    height: root.settings.indicatorHeight
                    radius: height / 2
                    width: slot.isActive ? root.settings.indicatorActiveWidth : root.settings.indicatorWidth
                    color: slot.needsAttention ? root.settings.attentionColor
                        : slot.isActive ? root.settings.indicatorActiveColor : root.settings.indicatorColor

                    Behavior on width {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.5
                        }
                    }

                    // Pulses while the app asks for attention
                    SequentialAnimation {
                        running: slot.needsAttention
                        loops: Animation.Infinite
                        onRunningChanged: {
                            if (!running)
                                indicator.opacity = 1
                        }

                        NumberAnimation {
                            target: indicator
                            property: "opacity"
                            to: 0.25
                            duration: 450
                        }
                        NumberAnimation {
                            target: indicator
                            property: "opacity"
                            to: 1
                            duration: 450
                        }
                    }
                }
            }
        }
    }

    // ---- While dragging ----------------------------------------------------------------------------------------

    // Where the dragged app will land among the pinned apps
    Rectangle {
        visible: root.dragAppId !== "" && root.dragValid
        x: root.markerX - width / 2
        y: (root.height - height) / 2
        width: 3
        height: root.settings.buttonSize - 8
        radius: 1.5
        color: root.settings.dragMarkerColor
    }

    // The dragged app, following the pointer. It's a little bigger, and dimmer where dropping does nothing.
    Image {
        visible: root.dragAppId !== ""
        x: Math.max(0, Math.min(root.width - width, root.dragX - width / 2))
        y: (root.height - height) / 2
        width: root.settings.iconSize * 1.2
        height: width
        source: root.iconFor(root.dragApp)
        sourceSize.width: root.settings.iconSize * 3
        sourceSize.height: root.settings.iconSize * 3
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        opacity: root.dragValid ? 0.95 : 0.5
    }

    // ---- The hover preview -------------------------------------------------------------------------------------

    PopupWindow {
        id: panel

        // 0 while hidden, 1 while shown. The window keeps its size; only the surface fades, because Windows draws the
        // thumbnails itself and they can't be scaled with it.
        property real shown: 0

        width: previewFlow.width + 24
        height: previewFlow.implicitHeight + 24
        // Opened on hover, so it never takes focus from the window you're working in
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            | Qt.WindowDoesNotAcceptFocus

        NumberAnimation {
            id: reveal

            target: panel
            property: "shown"
            duration: 160
            easing.type: Easing.OutCubic
            onFinished: {
                if (panel.shown === 0) {
                    root.endPeek()
                    panel.hide()
                }
            }
        }

        Rectangle {
            id: previewSurface

            anchors.fill: parent
            radius: 26
            color: root.settings.previewColor
            // No outline: the thin line around a popup looked like a window border
            border.width: 0
            border.color: root.settings.popupBorderColor
            opacity: panel.shown

            HoverHandler {
                id: panelHover

                onHoveredChanged: {
                    if (hovered)
                        closeTimer.stop()
                    else
                        closeTimer.restart()
                }
            }

            Flow {
                id: previewFlow

                readonly property int columnCount: Math.max(1, Math.min(previewOrder.count, root.settings.previewColumns))

                x: 12
                y: 12
                spacing: 8
                width: columnCount * (root.settings.previewThumbWidth + 24) + (columnCount - 1) * spacing

                Repeater {
                    model: previewOrder

                    delegate: WindowCard {
                        id: previewCard

                        readonly property var win: root.windowByHandle(hwnd, tasks.apps)

                        visible: win !== null
                        theme: root.theme
                        family: root.settings.iconFamily
                        closeIcon: root.settings.iconClose
                        thumbWidth: root.settings.previewThumbWidth
                        thumbHeight: root.settings.previewThumbHeight
                        title: win ? win.title : ""
                        icon: win ? win.icon : ""
                        active: win ? win.active : false
                        onActivated: {
                            root.closePreview()
                            tasks.activate(hwnd)
                        }
                        onCloseRequested: tasks.close(hwnd)
                        onHoverChanged: over => {
                            if (over)
                                root.peekWindow(hwnd)
                            else
                                root.endPeek()
                        }
                    }
                }
            }
        }
    }

    // ---- The context menu --------------------------------------------------------------------------------------

    BackdropPopup {
        id: menu

        // 0 while closed, 1 while open; the surface fades and grows with it
        property real reveal: 0

        width: root.settings.menuWidth
        height: menuColumn.implicitHeight + 16
        anchor: root
        theme: root.theme
        font.family: root.theme.popup.font.family
        font.pixelSize: 14
        font.weight: Font.Bold
        backdropItem: menuSurface

        enter: NumberAnimation {
            target: menu
            property: "reveal"
            to: 1
            duration: root.theme.popup.openDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1, 1]
        }
        exit: NumberAnimation {
            target: menu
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
            id: menuSurface

            anchors.fill: parent
            radius: 24
            color: root.settings.popupColor
            // No outline: the thin line around a popup looked like a window border
            border.width: 0
            border.color: root.settings.popupBorderColor
            opacity: menu.reveal
            scale: 0.94 + 0.06 * menu.reveal
            transformOrigin: root.bar.edge === "bottom" ? Item.Bottom : Item.Top

            Column {
                id: menuColumn

                x: 8
                y: 8
                width: parent.width - 16

                Repeater {
                    model: root.menuEntries

                    delegate: Item {
                        id: entryItem

                        required property var modelData

                        width: menuColumn.width
                        height: modelData.kind === "separator" ? 9 : modelData.kind === "header" ? 56 : 44

                        // The app's name, with its icon
                        Row {
                            visible: entryItem.modelData.kind === "header"
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                height: 28
                                source: entryItem.modelData.kind === "header" ? entryItem.modelData.image : ""
                                sourceSize.width: 56
                                sourceSize.height: 56
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                width: menuColumn.width - 12 - 28 - 12 - 12
                                text: entryItem.modelData.kind === "header" ? entryItem.modelData.text : ""
                                elide: Text.ElideRight
                                color: root.theme.colors.text
                                font.pixelSize: 15
                                font.weight: Font.ExtraBold
                            }
                        }

                        Rectangle {
                            visible: entryItem.modelData.kind === "separator"
                            anchors.centerIn: parent
                            width: parent.width - 24
                            height: 1
                            color: root.theme.colors.divider
                        }

                        MenuRow {
                            visible: entryItem.modelData.kind === "item"
                            anchors.fill: parent
                            enabled: entryItem.modelData.enabled === true
                            theme: root.theme
                            family: root.settings.iconFamily
                            glyph: entryItem.modelData.glyph !== undefined ? entryItem.modelData.glyph : ""
                            image: entryItem.modelData.image !== undefined ? entryItem.modelData.image : ""
                            emoji: entryItem.modelData.emoji !== undefined ? entryItem.modelData.emoji : ""
                            text: entryItem.modelData.text !== undefined ? entryItem.modelData.text : ""
                            onTriggered: root.runMenuAction(entryItem.modelData)
                        }
                    }
                }
            }
        }
    }
}
