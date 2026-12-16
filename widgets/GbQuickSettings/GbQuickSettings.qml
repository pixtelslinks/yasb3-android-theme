// %USERPROFILE%\.config\yasb\widgets\GbQuickSettings\GbQuickSettings.qml
//
// The status cluster at the top right (network, Bluetooth, Do Not Disturb, sound, battery) and the Quick Settings
// panel it opens, in the Android 16/17 style (Material 3 Expressive).
//
// Tiles: a tile that's on is a rounded square, one that's off is a full pill, and it morphs between the two. A tile
// with a chevron has a selector: its icon switches the feature on or off, and the rest of the tile opens the selector
// (Wi-Fi networks, Bluetooth devices, power profiles) in place of the panel. The arrow at the top of a selector goes back.
//
// Everything you'd want to change is in `component Settings`, including every icon codepoint.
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

    // A battery drawn in QML: no outline, a dim body with the level filling it edge to edge, and the percentage inside
    // it, without the % sign. The number is dark on the filled part and light on the rest, so it can be read at any
    // level. No codepoints involved.
    component BatteryGlyph: Item {
        id: bg

        required property Theme theme
        property int level: 0
        property bool charging: false
        readonly property color trackColor: Qt.alpha(theme.colors.text, 0.50)
        readonly property color fillColor: charging ? theme.colors.success
            : level <= 15 ? theme.colors.critical : theme.colors.text
        // Dark gray on the fill. In light mode the fill is dark, and this is the light surface color.
        readonly property color onFillColor: theme.colors.card

        implicitWidth: 33
        implicitHeight: 16

        Rectangle {
            id: body

            width: 30
            height: 16
            radius: 5
            color: bg.trackColor

            // The number over the unfilled part. The fill covers it where it's filled.
            Label {
                anchors.centerIn: parent
                text: bg.level
                color: bg.theme.colors.text
                font.pixelSize: 11
                font.weight: Font.ExtraBold
            }

            // Square on the right while the battery isn't full, as in Android
            Rectangle {
                height: parent.height
                width: Math.max(3, parent.width * bg.level / 100)
                clip: true
                topLeftRadius: 5
                bottomLeftRadius: 5
                topRightRadius: bg.level >= 97 ? 5 : 1.5
                bottomRightRadius: bg.level >= 97 ? 5 : 1.5
                color: bg.fillColor

                // The same number, dark, clipped to the fill by the rectangle it sits in
                Label {
                    x: (body.width - width) / 2
                    y: (body.height - height) / 2
                    text: bg.level
                    color: bg.onFillColor
                    font.pixelSize: 11
                    font.weight: Font.ExtraBold
                }
            }
        }

        Rectangle {
            x: 30.5
            anchors.verticalCenter: body.verticalCenter
            width: 2.5
            height: 7
            radius: 1.2
            color: bg.level >= 97 ? bg.fillColor : bg.trackColor
        }
    }

    component RoundButton: Item {
        id: button

        required property Theme theme
        property string family
        property string icon
        property bool active: false
        property real size: 40
        signal clicked

        implicitWidth: size
        implicitHeight: size
        opacity: enabled ? 1 : 0.4

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: button.active ? button.theme.colors.accent : button.theme.colors.control

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: button.active ? button.theme.colors.textOnAccent : button.theme.colors.text
                opacity: hit.pressed ? 0.10 : hit.containsMouse ? 0.08 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 100 }
                }
            }
        }

        Glyph {
            anchors.centerIn: parent
            family: button.family
            size: 20
            text: button.icon
            color: button.active ? button.theme.colors.textOnAccent : button.theme.colors.text
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    // A Material 3 switch
    component Toggle: Item {
        id: sw

        required property Theme theme
        property bool checked: false
        signal toggled

        implicitWidth: 52
        implicitHeight: 32

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: sw.checked ? sw.theme.colors.accent : sw.theme.colors.control
            border.width: sw.checked ? 0 : 2
            border.color: sw.theme.colors.textTertiary

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            Rectangle {
                width: sw.checked ? 24 : 16
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: sw.checked ? parent.width - width - 4 : 8
                color: sw.checked ? sw.theme.colors.textOnAccent : sw.theme.colors.textTertiary

                Behavior on x {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.4
                    }
                }
                Behavior on width {
                    NumberAnimation { duration: 160 }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.toggled()
        }
    }

    // The expressive tile.
    // Non-selector tiles light up the whole tile and morph from a pill (off) to a rounded square (on), with no icon
    // background. Selector tiles keep a tonal pill body and light up/morph only the icon badge (except Wallpaper, which
    // keeps its chevron without an icon background).
    component Tile: Item {
        id: tile

        required property Theme theme
        property string family
        property string icon
        property string chevron
        property string title
        property string subtitle
        property bool active: false
        property bool hasSelector: chevron !== ""
        property bool iconBackground: hasSelector
        // false: the icon doesn't switch anything, and the whole tile opens the selector
        property bool iconToggles: true
        readonly property bool tileLit: !hasSelector && active
        signal toggled
        signal opened

        implicitHeight: 72
        opacity: enabled ? 1 : 0.5

        Rectangle {
            id: body

            anchors.fill: parent
            radius: tile.active ? 22 : height / 2
            color: tile.tileLit ? tile.theme.colors.accent : tile.theme.colors.control

            // The overshoot is what makes the morph feel springy
            Behavior on radius {
                NumberAnimation {
                    duration: 340
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
            Behavior on color {
                ColorAnimation { duration: 180 }
            }

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: tile.tileLit ? tile.theme.colors.textOnAccent : tile.theme.colors.text
                opacity: bodyHit.pressed ? 0.10 : bodyHit.containsMouse ? 0.08 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 100 }
                }
            }

            Rectangle {
                id: badge

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                // 48 in a 72 tile leaves 12 above and below, the same as to the left, so it sits evenly in the tile
                width: 48
                height: 48
                radius: tile.active ? 14 : height / 2
                color: !tile.iconBackground ? "transparent"
                    : tile.active ? tile.theme.colors.accent : Qt.alpha(tile.theme.colors.text, 0.08)

                Behavior on radius {
                    NumberAnimation {
                        duration: 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.6
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: 180 }
                }

                // Lights up on its own when the icon is a button
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: tile.active ? tile.theme.colors.textOnAccent : tile.theme.colors.text
                    opacity: badgeHit.pressed ? 0.16 : badgeHit.containsMouse ? 0.12 : 0
                }

                Glyph {
                    anchors.centerIn: parent
                    family: tile.family
                    size: 26
                    text: tile.icon
                    color: (tile.tileLit || (tile.iconBackground && tile.active))
                        ? tile.theme.colors.textOnAccent : tile.theme.colors.text
                }
            }

            Column {
                anchors.left: badge.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: tile.chevron !== "" ? 32 : 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Label {
                    width: parent.width
                    text: tile.title
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    font.weight: Font.ExtraBold
                    color: tile.tileLit ? tile.theme.colors.textOnAccent : tile.theme.colors.text
                }

                Label {
                    width: parent.width
                    text: tile.subtitle
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    color: tile.tileLit ? Qt.alpha(tile.theme.colors.textOnAccent, 0.8)
                        : tile.theme.colors.textSecondary
                }
            }

            Glyph {
                visible: tile.chevron !== ""
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                family: tile.family
                size: 20
                text: tile.chevron
                color: tile.tileLit ? Qt.alpha(tile.theme.colors.textOnAccent, 0.8) : tile.theme.colors.textSecondary
            }
        }

        MouseArea {
            id: bodyHit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (tile.hasSelector)
                    tile.opened()
                else
                    tile.toggled()
            }
        }

        // Over the body, only while the icon is a button of its own
        MouseArea {
            id: badgeHit

            x: badge.x
            width: badge.width
            height: badge.height
            anchors.verticalCenter: parent.verticalCenter
            enabled: tile.hasSelector && tile.iconToggles
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.toggled()
        }
    }

    // The Android 16/17 slider (Material 3 Expressive): a thick track split by a thin handle, with the icon inside the
    // active part. The ends are fully round, and the corners that face the handle are nearly square.
    // `value` is 0 to 100.
    component PillSlider: Item {
        id: slider

        required property Theme theme
        property string family
        property string icon
        property real value: 0
        property real dragValue: -1
        readonly property real shown: dragValue >= 0 ? dragValue : value
        property real trackHeight: 48
        property real outerRadius: 16
        readonly property real handleWidth: 4
        readonly property real gap: 6
        property real handleX: Math.max(0, Math.min(width - handleWidth, width * shown / 100 - handleWidth / 2))
        signal moved(real v)

        implicitHeight: trackHeight + 8

        Behavior on handleX {
            enabled: slider.dragValue < 0

            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        // Holds the dragged value for a moment after release, so the handle doesn't jump back before the service updates
        Timer {
            id: settle

            interval: 500
            onTriggered: slider.dragValue = -1
        }

        Rectangle {
            id: activeTrack

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, slider.handleX - slider.gap)
            height: slider.trackHeight
            visible: width > 0.5
            topLeftRadius: slider.outerRadius
            bottomLeftRadius: slider.outerRadius
            topRightRadius: 5
            bottomRightRadius: 5
            color: slider.theme.colors.accent
        }

        Rectangle {
            id: inactiveTrack

            x: slider.handleX + slider.handleWidth + slider.gap
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, slider.width - x)
            height: slider.trackHeight
            visible: width > 0.5
            topLeftRadius: 5
            bottomLeftRadius: 5
            topRightRadius: slider.outerRadius
            bottomRightRadius: slider.outerRadius
            color: slider.theme.colors.control
        }

        Rectangle {
            x: slider.handleX
            anchors.verticalCenter: parent.verticalCenter
            width: slider.handleWidth
            height: parent.height
            radius: width / 2
            color: slider.theme.colors.accent
        }

        Glyph {
            visible: slider.icon !== ""
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            family: slider.family
            size: 22
            text: slider.icon
            color: activeTrack.width > 52 ? slider.theme.colors.textOnAccent : slider.theme.colors.text
        }

        MouseArea {
            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.PointingHandCursor

            function update(px) {
                slider.dragValue = Math.round(Math.max(0, Math.min(1, px / width)) * 100)
                slider.moved(slider.dragValue)
            }

            onPressed: mouse => {
                settle.stop()
                update(mouse.x)
            }
            onPositionChanged: mouse => {
                if (pressed)
                    update(mouse.x)
            }
            onReleased: settle.restart()
            onCanceled: settle.restart()
        }
    }

    // Android's wavy progress line (Material 3 Expressive): a wave for the part played, which ripples while the track
    // plays and goes straight when it's paused, a straight line for the rest, and a handle between them.
    // Click or drag to seek; seeks on release.
    component WavyProgress: Item {
        id: wave

        required property Theme theme
        property real progress: 0
        // The length of the track, in seconds. With it, the line moves smoothly between the player's updates, which
        // come every half second or so, instead of jumping at each one.
        property real duration: 0
        // `progress`, carried forward in time since the last update
        property real flowing: progress
        property real base: progress
        property real stamp: Date.now()
        property real dragProgress: -1
        readonly property real shown: dragProgress >= 0 ? dragProgress : flowing
        property bool playing: false
        property real phase: 0
        signal seekRequested(real fraction)

        implicitHeight: 24

        // Holds the dragged position briefly after release so the handle doesn't snap back before the player updates
        Timer {
            id: waveSettle

            interval: 500
            onTriggered: wave.dragProgress = -1
        }

        NumberAnimation on phase {
            running: wave.playing && wave.visible
            from: 0
            to: Math.PI * 2
            duration: 1400
            loops: Animation.Infinite
        }

        // Each update from the player is the new starting point
        onProgressChanged: {
            base = progress
            stamp = Date.now()
            flowing = progress
        }

        onPhaseChanged: canvas.requestPaint()
        onShownChanged: canvas.requestPaint()
        onPlayingChanged: {
            base = progress
            stamp = Date.now()
            flowing = progress
            canvas.requestPaint()
        }

        // Every frame while it plays, the time since the last update is added to the position
        FrameAnimation {
            running: wave.playing && wave.visible && wave.duration > 0 && wave.dragProgress < 0
            onTriggered: wave.flowing = Math.min(1, wave.base + (Date.now() - wave.stamp) / 1000 / wave.duration)
        }

        onWidthChanged: canvas.requestPaint()
        onEnabledChanged: {
            if (!enabled) {
                waveSettle.stop()
                dragProgress = -1
            }
        }
        onVisibleChanged: {
            if (!visible) {
                waveSettle.stop()
                dragProgress = -1
            }
        }

        Canvas {
            id: canvas

            anchors.fill: parent

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const w = width
                const mid = height / 2
                const x = Math.max(0, Math.min(1, wave.shown)) * w
                ctx.lineCap = "round"
                ctx.lineWidth = 4

                // The part still to play
                if (x + 8 < w - 2) {
                    ctx.strokeStyle = Qt.alpha(wave.theme.colors.text, 0.25)
                    ctx.beginPath()
                    ctx.moveTo(x + 8, mid)
                    ctx.lineTo(w - 2, mid)
                    ctx.stroke()
                }

                // The part played
                const amplitude = wave.playing ? 3 : 0
                const length = 22
                const end = x - 6
                if (end > 2) {
                    ctx.strokeStyle = wave.theme.colors.accent
                    ctx.beginPath()
                    // The phase is added, which makes the wave travel to the left
                    const heightAt = px => mid + amplitude * Math.sin(px / length * 2 * Math.PI + wave.phase)
                    ctx.moveTo(2, heightAt(2))
                    for (let i = 4; i < end; i += 2)
                        ctx.lineTo(i, heightAt(i))
                    // The last point is at the exact end. Stopping at the last even pixel made the end jump forward every
                    // couple of pixels, while the handle, which doesn't round, moved smoothly.
                    ctx.lineTo(end, heightAt(end))
                    ctx.stroke()
                }
            }
        }

        Rectangle {
            x: Math.max(0, Math.min(wave.width - width, wave.shown * wave.width - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 20
            radius: 2
            color: wave.theme.colors.accent
        }

        MouseArea {
            anchors.fill: parent
            enabled: wave.enabled
            preventStealing: true
            cursorShape: Qt.PointingHandCursor

            function fractionAt(px) {
                return width > 0 ? Math.max(0, Math.min(1, px / width)) : 0
            }

            onPressed: mouse => {
                waveSettle.stop()
                wave.dragProgress = fractionAt(mouse.x)
            }
            onPositionChanged: mouse => {
                if (pressed)
                    wave.dragProgress = fractionAt(mouse.x)
            }
            onReleased: mouse => {
                const target = fractionAt(mouse.x)
                wave.dragProgress = target
                wave.seekRequested(target)
                waveSettle.restart()
            }
            onCanceled: {
                waveSettle.stop()
                wave.dragProgress = -1
            }
        }
    }

    // A button with no fill, for the controls on the media card
    component PlainButton: Item {
        id: plain

        required property Theme theme
        property string family
        property string icon
        property color color: theme.colors.text
        property real size: 36
        signal clicked

        implicitWidth: size
        implicitHeight: size
        opacity: enabled ? 1 : 0.4

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: plain.color
            opacity: plainHit.pressed ? 0.18 : plainHit.containsMouse ? 0.12 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        Glyph {
            anchors.centerIn: parent
            family: plain.family
            size: 20
            text: plain.icon
            color: plain.color
        }

        MouseArea {
            id: plainHit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: plain.clicked()
        }
    }

    // The media player, like Android 17's. The album art fills the card, blurred and darkened. At the top, the player's
    // note on the left and the switch between players on the right. In the middle, the title and artist on the left
    // and the play button on the right. At the bottom, previous, the wavy progress line, and next.
    // The play button is a pill while paused and a rounded square while playing, and it morphs between them.
    component MediaCard: Item {
        id: card

        required property Theme theme
        required property var player
        property string family
        property string iconPrevious
        property string iconNext
        property string iconPlay
        property string iconPause
        property string iconSwitch
        property string iconNote
        // The elapsed and total time under the progress line
        property bool showTimes: false
        // How blurred the album art is, 0 to 1, and how dark the layer over it is, 0 to 1
        property real artBlur: 0.45
        property real scrim: 0.38

        readonly property bool hasArt: player.thumbnail !== ""
        readonly property real cornerRadius: 28
        readonly property real artMargin: 28
        // Over the album art the text is white, whatever the theme. Without art it follows the theme.
        readonly property color textColor: hasArt ? "#FFFFFF" : theme.colors.text
        readonly property color secondaryColor: hasArt ? Qt.alpha("#FFFFFF", 0.85) : theme.colors.textSecondary

        function clock(seconds) {
            const s = Math.max(0, Math.floor(seconds))
            const r = s % 60
            return Math.floor(s / 60) + ":" + (r < 10 ? "0" : "") + r
        }

        implicitHeight: body.implicitHeight + 28

        Rectangle {
            anchors.fill: parent
            radius: card.cornerRadius
            color: card.theme.colors.control
        }

        // With no album art, a tint of the accent color instead
        Rectangle {
            visible: !card.hasArt
            anchors.fill: parent
            radius: card.cornerRadius
            color: Qt.alpha(card.theme.colors.accent, 0.16)
        }

        // The art is drawn bigger than the card, so the blur's soft edge is outside it. The effect isn't padded, so the
        // mask lines up with the art, and the mask is the card's shape inset by that margin.
        Image {
            id: art

            anchors.fill: parent
            anchors.margins: -card.artMargin
            visible: false
            source: card.player.thumbnail
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 640
            sourceSize.height: 640
            asynchronous: true
            smooth: true
        }

        // The art, blurred. It isn't drawn itself, it's the source of the next item.
        MultiEffect {
            id: blurredArt

            visible: false
            anchors.fill: art
            source: art
            autoPaddingEnabled: false
            blurEnabled: true
            blur: card.artBlur
            blurMax: 32
        }

        // The art cut to the card's rounded shape. This item is drawn at 3 times its size and averaged back down, so the
        // hard edge of the cut is smoothed by supersampling. That's what keeps it smooth over a see-through panel,
        // where nothing can be painted over the edge to hide it.
        Item {
            id: artClip

            visible: card.hasArt
            anchors.fill: art
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)

            MultiEffect {
                anchors.fill: parent
                source: blurredArt
                maskEnabled: true
                maskSource: artMask
            }
        }

        // The card's rounded shape, in the art's bounds
        Item {
            id: artMask

            anchors.fill: art
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)
            visible: false

            Rectangle {
                anchors.fill: parent
                anchors.margins: card.artMargin
                radius: card.cornerRadius
                antialiasing: true
                color: "black"
            }
        }

        Rectangle {
            visible: card.hasArt
            anchors.fill: parent
            radius: card.cornerRadius
            color: Qt.alpha("#000000", card.scrim)
        }

        Column {
            id: body

            x: 14
            y: 14
            width: parent.width - 28
            spacing: 4

            // The player's note, and the switch between players
            Item {
                width: body.width
                height: 32

                Glyph {
                    id: noteGlyph

                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    family: card.family
                    size: 20
                    text: card.iconNote
                    color: card.hasArt ? card.textColor : card.theme.colors.accent
                }

                // Click the note to bring the player to the front
                MouseArea {
                    anchors.fill: noteGlyph
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.player.openApp()
                }

                // With more than one player, this goes to the next. It has no fill, only a highlight under the pointer.
                PlainButton {
                    visible: card.player.sessionCount > 1
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: 32
                    theme: card.theme
                    family: card.family
                    icon: card.iconSwitch
                    color: card.textColor
                    onClicked: card.player.switchSession(1)
                }
            }

            // The title and artist, and the play button
            Item {
                width: body.width
                height: 52

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.right: playButton.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        width: parent.width
                        text: card.player.title !== "" ? card.player.title : card.player.appName
                        elide: Text.ElideRight
                        color: card.textColor
                        font.pixelSize: 18
                        font.weight: Font.ExtraBold
                    }

                    Label {
                        width: parent.width
                        text: card.player.artist !== "" ? card.player.artist : card.player.appName
                        elide: Text.ElideRight
                        color: card.secondaryColor
                        font.pixelSize: 13
                    }
                }

                Rectangle {
                    id: playButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 68
                    height: 46
                    radius: card.player.playing ? 16 : 23
                    color: card.theme.colors.accent
                    opacity: card.player.canPlayPause ? 1 : 0.4

                    Behavior on radius {
                        NumberAnimation {
                            duration: 340
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.6
                        }
                    }

                    // State layer
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: card.theme.colors.textOnAccent
                        opacity: playHit.pressed ? 0.12 : playHit.containsMouse ? 0.08 : 0
                    }

                    Glyph {
                        anchors.centerIn: parent
                        family: card.family
                        size: 18
                        text: card.player.playing ? card.iconPause : card.iconPlay
                        color: card.theme.colors.textOnAccent
                    }

                    MouseArea {
                        id: playHit

                        anchors.fill: parent
                        enabled: card.player.canPlayPause
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.player.playPause()
                    }
                }
            }

            // Previous, the progress line, and next
            Item {
                width: body.width
                height: card.showTimes ? 50 : 38

                PlainButton {
                    id: previousButton

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    enabled: card.player.canPrevious
                    theme: card.theme
                    family: card.family
                    icon: card.iconPrevious
                    color: card.textColor
                    onClicked: card.player.previous()
                }

                PlainButton {
                    id: nextButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    enabled: card.player.canNext
                    theme: card.theme
                    family: card.family
                    icon: card.iconNext
                    color: card.textColor
                    onClicked: card.player.next()
                }

                Column {
                    anchors.left: previousButton.right
                    anchors.leftMargin: 8
                    anchors.right: nextButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    WavyProgress {
                        id: mediaProgress

                        width: parent.width
                        theme: card.theme
                        enabled: card.player.canSeek
                        playing: card.player.playing
                        progress: card.player.duration > 0 ? card.player.position / card.player.duration : 0
                        duration: card.player.duration
                        onSeekRequested: fraction => card.player.seek(fraction * card.player.duration)
                    }

                    Item {
                        visible: card.showTimes
                        width: parent.width
                        height: 14

                        Label {
                            anchors.left: parent.left
                            text: card.clock(card.player.duration > 0
                                ? mediaProgress.shown * card.player.duration : card.player.position)
                            color: card.secondaryColor
                            font.pixelSize: 12
                        }

                        Label {
                            anchors.right: parent.right
                            visible: card.player.duration > 0
                            text: card.clock(card.player.duration)
                            color: card.secondaryColor
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }

    // One wallpaper in the selector. The picture is cut to a rounded shape by a mask drawn at 3 times its size and
    // averaged back down, which keeps the edge smooth over the see-through panel.
    component ThumbTile: Item {
        id: thumb

        required property Theme theme
        required property string path
        property string family
        property string checkIcon
        property bool selected: false
        readonly property real cornerRadius: 14
        signal clicked

        WallpaperThumbnail {
            id: maker

            path: thumb.path
            size: Qt.size(Math.round(thumb.width * 2), Math.round(thumb.height * 2))
        }

        Rectangle {
            anchors.fill: parent
            radius: thumb.cornerRadius
            color: thumb.theme.colors.control
        }

        Image {
            id: thumbImage

            anchors.fill: parent
            visible: false
            source: maker.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
        }

        // The picture cut to a rounded shape, drawn at 3 times its size and averaged back down (see the media card)
        Item {
            id: thumbClip

            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)

            MultiEffect {
                anchors.fill: parent
                source: thumbImage
                maskEnabled: true
                maskSource: thumbMask
            }
        }

        Item {
            id: thumbMask

            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)
            visible: false

            Rectangle {
                anchors.fill: parent
                radius: thumb.cornerRadius
                antialiasing: true
                color: "black"
            }
        }

        // State layer
        Rectangle {
            anchors.fill: parent
            radius: thumb.cornerRadius
            color: "#FFFFFF"
            opacity: hit.pressed ? 0.20 : hit.containsMouse ? 0.10 : 0

            Behavior on opacity {
                NumberAnimation { duration: 100 }
            }
        }

        // The one in use: an outline in the accent color, and a check
        Rectangle {
            visible: thumb.selected
            anchors.fill: parent
            radius: thumb.cornerRadius
            color: "transparent"
            border.width: 3
            border.color: thumb.theme.colors.accent
            antialiasing: true
        }

        Rectangle {
            visible: thumb.selected
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            width: 24
            height: 24
            radius: 12
            color: thumb.theme.colors.accent

            Glyph {
                anchors.centerIn: parent
                family: thumb.family
                size: 16
                text: thumb.checkIcon
                color: thumb.theme.colors.textOnAccent
            }
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: thumb.clicked()
        }
    }

    // The account's picture in a circle, or a person when there's no picture. The circle is cut by a mask drawn at 3 times
    // its size and averaged back down, like the media card's.
    component Avatar: Item {
        id: avatar

        required property Theme theme
        property string family
        property url source
        property string fallbackIcon

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: avatar.theme.colors.control
        }

        Image {
            id: avatarImage

            anchors.fill: parent
            visible: false
            source: avatar.source
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 128
            sourceSize.height: 128
            asynchronous: true
            smooth: true
        }

        Item {
            anchors.fill: parent
            visible: avatarImage.status === Image.Ready
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)

            MultiEffect {
                anchors.fill: parent
                source: avatarImage
                maskEnabled: true
                maskSource: avatarMask
            }
        }

        Item {
            id: avatarMask

            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(width * 3, height * 3)
            visible: false

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                antialiasing: true
                color: "black"
            }
        }

        Glyph {
            visible: avatarImage.status !== Image.Ready
            anchors.centerIn: parent
            family: avatar.family
            size: parent.width * 0.55
            text: avatar.fallbackIcon
            color: avatar.theme.colors.textSecondary
        }
    }

    // The top of a selector: a back arrow, a title with a line under it, and whatever you put inside it on the right
    component PageHeader: Item {
        id: header

        required property Theme theme
        property string family
        property string backIcon
        property string title
        property string subtitle
        default property alias trailing: trailingRow.data
        signal back

        implicitHeight: 48

        RoundButton {
            id: backButton

            anchors.verticalCenter: parent.verticalCenter
            theme: header.theme
            family: header.family
            icon: header.backIcon
            onClicked: header.back()
        }

        Column {
            anchors.left: backButton.right
            anchors.leftMargin: 12
            anchors.right: trailingRow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            Label {
                width: parent.width
                text: header.title
                elide: Text.ElideRight
                color: header.theme.colors.text
                font.pixelSize: 17
                font.weight: Font.ExtraBold
            }

            Label {
                visible: header.subtitle !== ""
                width: parent.width
                text: header.subtitle
                elide: Text.ElideRight
                color: header.theme.colors.textSecondary
                font.pixelSize: 12
            }
        }

        Row {
            id: trailingRow

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
    }

    // A row of a selector: a round icon, a title with a line under it, and a check or lock on the right
    component ListRow: Item {
        id: row

        required property Theme theme
        property string family
        property string icon
        property string title
        property string subtitle
        property string trailingIcon
        property bool selected: false
        signal clicked

        implicitHeight: 60
        opacity: enabled ? 1 : 0.5

        Rectangle {
            anchors.fill: parent
            radius: 22
            color: row.selected ? Qt.alpha(row.theme.colors.accent, 0.20) : "transparent"

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            // State layer
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: row.theme.colors.text
                opacity: hit.pressed ? 0.10 : hit.containsMouse ? 0.08 : 0
            }
        }

        Rectangle {
            id: badge

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: row.selected ? row.theme.colors.accent : row.theme.colors.control

            Glyph {
                anchors.centerIn: parent
                family: row.family
                size: 21
                text: row.icon
                color: row.selected ? row.theme.colors.textOnAccent : row.theme.colors.text
            }
        }

        Column {
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.right: trailing.left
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
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: text === "" ? 0 : implicitWidth
            family: row.family
            size: 20
            text: row.trailingIcon
            color: row.selected ? row.theme.colors.accent : row.theme.colors.textSecondary
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }

    // A Bluetooth device row. The fields are the ones of a row of `devices` and `nearby`.
    component BluetoothRow: ListRow {
        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property int battery
        required property bool canConnect
    }

    // A small heading above a group of rows
    component SectionLabel: Label {
        required property Theme theme

        leftPadding: 12
        topPadding: 6
        color: theme.colors.textTertiary
        font.pixelSize: 12
        font.weight: Font.ExtraBold
    }

    // Qt 6 Flickable rate-limits rapid mouse-wheel ticks; accumulate every wheel step smoothly instead
    component SmoothFlickable: Item {
        id: scrollArea

        property real wheelStep: 62
        property real clipRadius: 22
        property real clipHorizontalMargin: 0
        property alias contentHeight: flick.contentHeight
        property alias contentY: flick.contentY
        default property alias content: flick.flickableData

        Flickable {
            id: flick

            property real wheelTargetY: 0

            function clampY(y) {
                const maxY = Math.max(originY, originY + contentHeight - height)
                return Math.max(originY, Math.min(maxY, y))
            }

            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            layer.enabled: scrollArea.clipRadius > 0 && contentHeight > height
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

                target: flick
                property: "contentY"
                duration: 110
                easing.type: Easing.OutCubic
            }

            WheelHandler {
                onWheel: event => {
                    if (flick.contentHeight <= flick.height) {
                        event.accepted = false
                        return
                    }

                    if (event.pixelDelta.y !== 0) {
                        wheelAnim.stop()
                        flick.contentY = flick.clampY(flick.contentY - event.pixelDelta.y)
                        event.accepted = true
                        return
                    }

                    const delta = event.angleDelta.y / 120 * scrollArea.wheelStep
                    if (delta === 0) {
                        event.accepted = false
                        return
                    }

                    const baseY = wheelAnim.running ? flick.wheelTargetY : flick.contentY
                    flick.wheelTargetY = flick.clampY(baseY - delta)
                    wheelAnim.to = flick.wheelTargetY
                    wheelAnim.restart()
                    event.accepted = true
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
                anchors.leftMargin: scrollArea.clipHorizontalMargin
                anchors.rightMargin: scrollArea.clipHorizontalMargin
                radius: scrollArea.clipRadius
                antialiasing: true
                color: "black"
            }
        }
    }

    // ---- Options -----------------------------------------------------------------------------------------------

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
        // Change them to use another icon font.
        property string iconWifi: "\ue63e"          // wifi
        property string iconWifi2: "\ue4d9"         // wifi_2_bar
        property string iconWifi1: "\ue4ca"         // wifi_1_bar
        property string iconWifiOff: "\ue648"       // wifi_off
        property string iconEthernet: "\ue8be"      // settings_ethernet
        property string iconMobile: "\ue202"        // signal_cellular_alt
        property string iconOtherNetwork: "\ueb2f"  // lan
        property string iconBluetooth: "\ue1a7"     // bluetooth
        property string iconBluetoothOn: "\ue1a8"   // bluetooth_connected
        property string iconBluetoothOff: "\ue1a9"  // bluetooth_disabled
        property string iconDnd: "\ue644"           // do_not_disturb_on
        property string iconDark: "\ue51c"          // dark_mode
        property string iconLight: "\ue518"         // light_mode
        property string iconVolumeUp: "\ue050"      // volume_up
        property string iconVolumeDown: "\ue04d"    // volume_down
        property string iconVolumeMute: "\ue04e"    // volume_mute
        property string iconVolumeOff: "\ue04f"     // volume_off
        property string iconBrightness: "\ue1ae"    // brightness_medium
        property string iconSettings: "\ue8b8"      // settings
        property string iconLock: "\ue897"          // lock
        property string iconVpn: "\ue0da"          // vpn_key
        property string iconPower: "\ue8ac"        // power_settings_new
        property string iconSignOut: "\ue9ba"      // logout
        property string iconSleep: "\uef44"        // bedtime
        property string iconHibernate: "\ueb3b"    // ac_unit: stored cold
        property string iconRestart: "\uf053"      // restart_alt
        property string iconPerson: "\ue7fd"       // person: for an account with no picture
        property string iconBolt: "\uea0b"          // bolt
        property string iconBack: "\ue5c4"          // arrow_back
        property string iconRefresh: "\ue5d5"       // refresh
        property string iconChevron: "\ue5cc"       // chevron_right
        property string iconCheck: "\ue5ca"         // check
        property string iconSpeaker: "\ue32d"       // speaker
        property string iconEco: "\uea35"           // eco: low power, and the efficiency power mode
        property string iconBalanced: "\ue429"      // tune: the balanced power mode
        property string iconPlan: "\ue322"          // memory: a power plan
        // The media player
        property string iconPrevious: "\ue045"     // skip_previous
        property string iconNext: "\ue044"         // skip_next
        property string iconPlay: "\ue037"         // play_arrow
        property string iconPause: "\ue034"        // pause
        property string iconSwitch: "\ue8d4"       // swap_horiz: the next player
        property string iconNote: "\ue405"         // music_note: marks the media card
        // The media card
        property bool mediaShowTimes: false         // the elapsed and total time under the progress line
        property real mediaArtBlur: 0.45            // how blurred the album art behind the card is, 0 to 1
        property real mediaScrim: 0.38              // how dark the layer over the album art is, 0 to 1
        // The Power page. true: signing out, restarting and shutting down take a second tap to confirm, because YASB
        // quits and Windows goes ahead at once, with no further question.
        property bool powerConfirm: true

        // The key icon, leftmost on the bar, while a VPN is connected. YASB's network service only reports the one
        // connection Windows uses for the internet, so a VPN shows up there only when it carries all your traffic. To also
        // catch the others, a short PowerShell command looks for a connected Windows VPN, and for a connected network
        // adapter whose description matches `vpnPattern` (a regular expression), when the network changes and every
        // `vpnCheckSeconds`. 0 seconds turns that check off.
        property bool vpnFromNetwork: true
        property int vpnCheckSeconds: 30
        property string vpnPattern: "VPN|WireGuard|Wintun|TAP-Windows|OpenVPN|NordLynx|Tailscale|Mullvad|AnyConnect|GlobalProtect|PANGP|Fortinet|Check Point"
        // A keyboard shortcut for the panel, from anywhere in Windows. "" for none. Win+A is Windows' own quick settings,
        // and YASB can't take a shortcut Windows already uses, so this is Win+Alt+A, which Windows leaves free.
        property string hotkey: "win+alt+a"
        // Colors from the wallpaper. When the wallpaper changes, matugen makes a new theme from it, and YASB applies
        // that as soon as it's written. It needs matugen installed (https://github.com/InioX/matugen) and the files
        // in this config's `matugen` folder. See README.md.
        property bool matugenEnabled: true
        // The program, if it isn't on your PATH: the full path to matugen.exe
        property string matugenPath: "matugen"
        // Which templates to make, and where to write them: this config's `matugen\config.toml`
        property string matugenConfig: "C:\\Users\\pixtelslinks\\.config\\yasb\\matugen\\config.toml"
        // How the palette is made: scheme-tonal-spot (Android's own), scheme-expressive, scheme-vibrant,
        // scheme-fidelity, scheme-content, scheme-neutral, scheme-monochrome, scheme-rainbow, scheme-fruit-salad
        property string matugenType: "scheme-tonal-spot"
        // Which of the wallpaper's main colors the palette is built on: 0 is the most dominant, then 1, 2, 3 and 4.
        // Matugen asks you to pick one if this isn't given, which can't be answered from a bar.
        property int matugenSourceColor: 0
        // -1 for the least contrast, 0 for Material's own, 1 for the most
        property real matugenContrast: 0
        // true: also make the theme from the wallpaper that's on screen when the panel is first opened, not only
        // from the ones picked after that
        property bool matugenOnStart: false
        // Energy saver. The percentage Windows turns it on at, when the tile turns it off and has no earlier value to put
        // back. 0 is "never". 20 is Windows' own.
        property int energySaverOffPercent: 20
        // The wallpaper selector. The folders it looks in, with their subfolders. Empty for your Pictures folder.
        property var wallpaperFolders: ["C:\\Users\\pixtelslinks\\Pictures\\Wallpapers"]
        // The transition when you pick one: circle, slide_top, diamond or split. "" for none.
        property string wallpaperAnimation: ""
        property int wallpaperColumns: 2
        property int wallpaperThumbHeight: 104
        // The tallest the grid gets before it scrolls
        property int wallpaperMaxHeight: 420
        property string iconWallpaper: "\ue1bc"     // wallpaper
        property string iconShuffle: "\ue043"       // shuffle
        // Bluetooth device types
        property string iconHeadset: "\ue310"       // headset
        property string iconPhone: "\ue32c"         // smartphone
        property string iconTablet: "\ue32f"        // tablet
        property string iconLaptop: "\ue31e"        // laptop
        property string iconComputer: "\ue30a"      // computer
        property string iconKeyboard: "\ue312"      // keyboard
        property string iconMouse: "\ue323"         // mouse
        property string iconController: "\ue30f"    // gamepad
        property string iconWatch: "\ue334"         // watch
        property string iconCamera: "\ue412"        // photo_camera

        // Which Quick Settings tiles to show, and in what order.
        // Available: "internet", "bluetooth", "dnd", "darkTheme", "energySaver", "powerProfile", "wallpaper"
        property list<string> tiles: [
            "internet",
            "bluetooth",
            "dnd",
            // "darkTheme",
            "energySaver",
            "powerProfile",
            "wallpaper"
        ]

        // The cluster on the bar
        property int pillHeight: 28
        property real iconSize: 18
        property color textColor: theme.colors.text
        property color hoverColor: theme.colors.hover
        property color pressedColor: theme.colors.pressed
        // true: the Bluetooth icon appears only while a device is connected. false: whenever Bluetooth is on, as the
        // plain icon, and as the connected icon while a device is connected.
        property bool bluetoothOnlyWhenConnected: false

        // Windows Settings, and how to lock the PC
        property var settingsCommand: "start ms-settings:"

        // The panel
        property int panelWidth: 392
        // The tallest a list of networks or devices gets before it scrolls
        property int listMaxHeight: 330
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

    // ---- State -------------------------------------------------------------------------------------------------

    // The place of this screen's wallpaper among the images, or -1
    property int currentWallpaper: -1

    // A connected VPN: the network service says the VPN is the connection in use, or the adapter check found one
    property bool vpnAdapter: false
    readonly property bool vpnActive: (settings.vpnFromNetwork && net.primary.kind === "other") || vpnAdapter

    // The Power page: the action waiting for its second tap, if any
    property string confirmAction: ""

    // The wallpaper the theme was last made from, one waiting for matugen to finish, and whether the first wallpaper
    // has been seen
    property string themedWallpaper: ""
    property string pendingWallpaper: ""
    property bool matugenBusy: false
    property bool wallpaperSeen: false

    // main, internet, bluetooth, power, output, wallpaper or session (the Power page)
    property string page: "main"
    // The Wi-Fi network that's waiting for a password
    property string joinSsid: ""

    readonly property string netIcon: {
        const p = net.primary
        switch (p.kind) {
        case "wifi":
            return p.signal >= 67 ? settings.iconWifi : p.signal >= 34 ? settings.iconWifi2 : settings.iconWifi1
        case "ethernet":
            return settings.iconEthernet
        case "mobile":
            return settings.iconMobile
        case "other":
            return settings.iconOtherNetwork
        default:
            return settings.iconWifiOff
        }
    }

    readonly property string netText: {
        const p = net.primary
        switch (p.kind) {
        case "wifi":
            return p.ssid || p.name
        case "ethernet":
            return "Ethernet"
        case "mobile":
            return p.mobileType || "Mobile data"
        case "other":
            return p.name || "Connected"
        default:
            return wifi.available && !wifi.enabled ? "Off" : "Not connected"
        }
    }

    readonly property string btText: {
        if (!bt.radioOn)
            return "Off"
        const n = bt.connected.length
        if (n === 0)
            return "On"
        return n === 1 ? bt.connected[0] : bt.connected[0] + " +" + (n - 1)
    }

    readonly property string dndText: dnd.status === "priority" ? "Priority only"
        : dnd.status === "alarms" ? "Alarms only" : "Off"

    readonly property string volumeIcon: audio.muted ? settings.iconVolumeOff
        : audio.volume === 0 ? settings.iconVolumeMute
        : audio.volume < 50 ? settings.iconVolumeDown : settings.iconVolumeUp

    readonly property string batteryText: {
        if (!power.available)
            return "Quick settings"
        const d = power.data
        if (d.charging)
            return d.percent + "% · Charging"
        if (d.pluggedIn)
            return d.percent + "% · Plugged in"
        return d.timeNatural ? d.percent + "% · " + d.timeNatural + " left" : d.percent + "%"
    }

    // Windows has one power mode for when the PC is plugged in and another for battery. This is the one in use.
    readonly property string powerSource: power.available && !power.data.pluggedIn ? "dc" : "ac"
    readonly property string modeId: !PowerModes.supported ? ""
        : powerSource === "dc" ? PowerModes.dcModeId : PowerModes.acModeId

    // Makes the theme from this wallpaper. Matugen writes the theme file, and YASB applies it by itself.
    function applyColors(path) {
        if (!settings.matugenEnabled || path === "" || path === themedWallpaper)
            return
        // Matugen runs one at a time. The latest wallpaper waits its turn.
        if (matugenBusy) {
            pendingWallpaper = path
            return
        }
        themedWallpaper = path
        pendingWallpaper = ""
        matugenBusy = true
        const command = [settings.matugenPath, "image", path, "--config", settings.matugenConfig,
            "--type", settings.matugenType, "--source-color-index", String(settings.matugenSourceColor)]
        if (settings.matugenContrast !== 0)
            command.push("--contrast", String(settings.matugenContrast))
        matugen.command = command
        matugen.run()
    }

    function matugenDone() {
        matugenBusy = false
        if (pendingWallpaper !== "")
            applyColors(pendingWallpaper)
    }

    // ---- Energy saver ----
    // Windows' Energy saver turns itself on when the battery falls to a percentage, which is a setting of the power plan.
    // Setting it to 100 turns Energy saver on at once, and back to what it was turns it off. Windows has no call to
    // switch it directly. `powercfg` reads and sets it, and works on your own power plan without administrator rights.
    // The percentage as it was read, or -1 before it's read. 100 means Energy saver is on while on battery.
    property int saverThreshold: -1
    // The percentage before the tile turned it on, so that turning it off puts it back
    property int saverBefore: -1
    readonly property bool saverOn: saverThreshold === 100

    function parseSaver(text) {
        // The last number in the output is the on-battery setting. Matching numbers, not words, keeps it working in
        // every language of Windows.
        const values = text.match(/0x[0-9a-fA-F]+/g)
        saverThreshold = values !== null && values.length > 0 ? parseInt(values[values.length - 1], 16) : -1
    }

    function setSaverThreshold(percent) {
        saverWrite.command = "powercfg /setdcvalueindex SCHEME_CURRENT SUB_ENERGYSAVER ESBATTTHRESHOLD " + percent
            + " && powercfg /setactive SCHEME_CURRENT"
        saverWrite.run()
    }

    function toggleEnergySaver() {
        if (saverOn) {
            setSaverThreshold(saverBefore >= 0 && saverBefore !== 100 ? saverBefore : settings.energySaverOffPercent)
        } else {
            saverBefore = saverThreshold
            setSaverThreshold(100)
        }
    }

    function modeName(id) {
        switch (id) {
        case "efficiency":
            return "Efficiency"
        case "balanced":
            return "Balanced"
        case "performance":
            return "Performance"
        default:
            return "Unavailable"
        }
    }

    function modeIcon(id) {
        switch (id) {
        case "efficiency":
            return settings.iconEco
        case "performance":
            return settings.iconBolt
        default:
            return settings.iconBalanced
        }
    }

    function bluetoothKindIcon(kind) {
        switch (kind) {
        case "headphones":
        case "headset":
            return settings.iconHeadset
        case "speaker":
            return settings.iconSpeaker
        case "phone":
            return settings.iconPhone
        case "tablet":
            return settings.iconTablet
        case "laptop":
            return settings.iconLaptop
        case "computer":
            return settings.iconComputer
        case "keyboard":
            return settings.iconKeyboard
        case "mouse":
            return settings.iconMouse
        case "controller":
            return settings.iconController
        case "watch":
            return settings.iconWatch
        case "camera":
            return settings.iconCamera
        default:
            return settings.iconBluetooth
        }
    }

    function bluetoothSubtitle(address, connected, battery) {
        if (bt.pending === address)
            return connected ? "Disconnecting…" : "Connecting…"
        if (!connected)
            return "Not connected"
        return battery >= 0 ? "Connected · " + battery + "%" : "Connected"
    }

    function toggleDevice(address, connected, canConnect) {
        if (!canConnect)
            return
        if (connected)
            bt.disconnectDevice(address)
        else
            bt.connectDevice(address)
    }

    // A tap on a network: leave it if it's the current one, ask for the password of a new secured one, else join it
    function joinNetwork(ssid, secured, known, connected) {
        if (ssid === "")
            return
        if (connected) {
            wifi.disconnectNetwork()
            return
        }
        if (secured && !known) {
            joinSsid = ssid
            return
        }
        joinSsid = ""
        wifi.connectTo(ssid, "", true)
    }

    function submitPassword(password) {
        if (joinSsid === "")
            return
        wifi.connectTo(joinSsid, password, true)
        joinSsid = ""
    }

    function toggleTile(id) {
        switch (id) {
        case "internet":
            wifi.setEnabled(!wifi.enabled)
            break
        case "bluetooth":
            bt.setRadio(!bt.radioOn)
            break
        case "dnd":
            dnd.toggle("priority")
            break
        case "darkTheme":
            winTheme.toggle()
            break
        case "energySaver":
            toggleEnergySaver()
            break
        }
    }

    function openTile(id) {
        switch (id) {
        case "internet":
            openPage("internet")
            break
        case "bluetooth":
            openPage("bluetooth")
            break
        case "powerProfile":
            openPage("power")
            break
        case "wallpaper":
            openPage("wallpaper")
            break
        }
    }

    // The actions of the Power page. `confirm`: needs a second tap, when `powerConfirm` is on.
    readonly property var sessionActions: [
        { action: "lock", title: "Lock", icon: settings.iconLock, confirm: false },
        { action: "signout", title: "Sign out", icon: settings.iconSignOut, confirm: true },
        { action: "sleep", title: "Sleep", icon: settings.iconSleep, confirm: false },
        { action: "hibernate", title: "Hibernate", icon: settings.iconHibernate, confirm: false },
        { action: "restart", title: "Restart", icon: settings.iconRestart, confirm: true },
        { action: "shutdown", title: "Shut down", icon: settings.iconPower, confirm: true }
    ]

    function runSession(entry) {
        if (entry.confirm && settings.powerConfirm && confirmAction !== entry.action) {
            confirmAction = entry.action
            confirmTimer.restart()
            return
        }
        confirmAction = ""
        popup.close()
        session.run(entry.action)
    }

    function uptimeText(seconds) {
        if (seconds <= 0)
            return ""
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return "Up " + days + " d " + hours + " h"
        if (hours > 0)
            return "Up " + hours + " h " + minutes + " min"
        return "Up " + minutes + " min"
    }

    function openPage(name) {
        joinSsid = ""
        if (name === "power") {
            PowerModes.refresh()
            PowerPlans.refresh()
        }
        if (name === "wallpaper")
            library.refresh()
        if (name === "session") {
            confirmAction = ""
            session.refresh()
        }
        if (name === "output")
            audio.refreshApps()
        page = name
    }

    // The height of whatever the panel shows, so the panel is as tall as its page
    readonly property real pageHeight: page === "internet" ? internetPage.implicitHeight
        : page === "bluetooth" ? bluetoothPage.implicitHeight
        : page === "power" ? powerPage.implicitHeight
        : page === "output" ? outputPage.implicitHeight
        : page === "wallpaper" ? wallpaperPage.implicitHeight
        : page === "session" ? sessionPage.implicitHeight : col.implicitHeight

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        page = "main"
        if (settings.tiles.includes("energySaver"))
            saverRead.run()
        const start = mapToGlobal(0, 0)
        // Kept inside this bar's screen. Its window spans the screen, and a screen to the left of the main one has
        // negative coordinates, so the limits come from the window, not from 0.
        const window = root.Window.window
        popup.x = Math.round(Math.max(window.x + 8,
            Math.min(window.x + window.width - popup.width - 8, start.x + width - popup.width)))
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

    Component.onCompleted: {
        if (settings.tiles.includes("energySaver"))
            saverRead.run()
    }

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    // ---- Services ----------------------------------------------------------------------------------------------

    // Opens and closes the panel. Only the bar on the screen with the window you're using answers.
    Hotkey {
        keys: root.settings.hotkey
        screen: "active"
        onActivated: root.togglePopup()
    }

    NetworkConnections {
        id: net
    }

    // Scans for networks, which is costly, so only while the Internet selector is open
    WifiNetworks {
        id: wifi

        watching: popup.visible && root.page === "internet"
    }

    // Reads the devices only while the Bluetooth selector is open. The radio and the connected devices always update.
    BluetoothMonitor {
        id: bt

        watching: popup.visible && root.page === "bluetooth"
    }

    AudioOutput {
        id: audio
    }

    BatteryMonitor {
        id: power
    }

    DoNotDisturb {
        id: dnd
    }

    WindowsTheme {
        id: winTheme
    }

    DisplayBrightness {
        id: screenLight

        window: root.Window.window
    }

    // What's playing. Reads the position often only while the panel is open.
    NowPlaying {
        id: media

        positionInterval: popup.visible ? 500 : 5000
    }

    // The wallpapers in the folders, and setting them
    WallpaperLibrary {
        id: library

        folders: root.settings.wallpaperFolders
        transition: root.settings.wallpaperAnimation
    }

    Connections {
        target: library

        function onCurrentChanged() {
            root.currentWallpaper = library.currentIndex(root.bar.screenName)
            const i = root.currentWallpaper
            if (i < 0 || i >= library.images.length)
                return
            const path = library.images[i].path
            // The first wallpaper seen is the one already on screen, and the theme already follows it
            if (!root.wallpaperSeen) {
                root.wallpaperSeen = true
                if (!root.settings.matugenOnStart) {
                    root.themedWallpaper = path
                    return
                }
            }
            root.applyColors(path)
        }

        function onWallpaperSet(path) {
            root.currentWallpaper = library.currentIndex(root.bar.screenName)
            root.wallpaperSeen = true
            root.applyColors(path)
        }
    }

    // Makes the theme from a wallpaper
    Process {
        id: matugen

        onFinished: root.matugenDone()
        onFailed: root.matugenDone()
    }

    // The signed-in user, and lock, sign out, sleep and the rest
    PowerSession {
        id: session
    }

    // An unconfirmed tap on the Power page is forgotten after a few seconds
    Timer {
        id: confirmTimer

        interval: 3500
        onTriggered: root.confirmAction = ""
    }

    // Looks for a connected VPN: a Windows VPN connection, or a network adapter that's up and has a VPN-like description
    Process {
        id: vpnRead

        onFinished: root.vpnAdapter = vpnRead.output.indexOf("vpn") >= 0
    }

    function checkVpn() {
        if (settings.vpnCheckSeconds <= 0)
            return
        const script = "$found = @(Get-VpnConnection -ErrorAction SilentlyContinue | Where-Object { $_.ConnectionStatus -eq 'Connected' }).Count; "
            + "$found += @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -match '"
            + settings.vpnPattern + "' }).Count; if ($found -gt 0) { 'vpn' } else { 'none' }"
        vpnRead.command = ["powershell.exe", "-NoProfile", "-WindowStyle", "Hidden", "-Command", script]
        vpnRead.run()
    }

    // Every so often, and a moment after the network changes, since an adapter takes a moment to come up
    Timer {
        interval: Math.max(1, root.settings.vpnCheckSeconds) * 1000
        running: root.settings.vpnCheckSeconds > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkVpn()
    }

    Timer {
        id: vpnSoon

        interval: 2000
        onTriggered: root.checkVpn()
    }

    Connections {
        target: net

        function onPrimaryChanged() {
            vpnSoon.restart()
        }
    }

    // Reads the Energy saver setting (`/qh` because Windows 11 hides SUB_ENERGYSAVER from `/query`)
    Process {
        id: saverRead

        command: ["powercfg.exe", "/qh", "SCHEME_CURRENT", "SUB_ENERGYSAVER", "ESBATTTHRESHOLD"]
        onFinished: root.parseSaver(saverRead.output)
    }

    // Sets it, then reads it again
    Process {
        id: saverWrite

        onFinished: saverRead.run()
        onFailed: saverRead.run()
    }

    Process {
        id: settingsProcess

        command: root.settings.settingsCommand
    }

    // ---- The cluster on the bar --------------------------------------------------------------------------------

    Rectangle {
        id: pill

        anchors.verticalCenter: parent.verticalCenter
        height: root.settings.pillHeight
        width: cluster.implicitWidth + 24
        radius: height / 2
        color: bar_hit.pressed ? root.settings.pressedColor
            : (bar_hit.containsMouse || popup.visible) ? root.settings.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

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

        Row {
            id: cluster

            anchors.centerIn: parent
            height: parent.height
            spacing: 12

            // A VPN is connected
            Glyph {
                visible: root.vpnActive
                anchors.verticalCenter: parent.verticalCenter
                family: root.settings.iconFamily
                size: root.settings.iconSize
                text: root.settings.iconVpn
                color: root.settings.textColor
            }

            // Sound: the volume-off icon while it's muted or at zero
            Glyph {
                visible: audio.muted || audio.volume === 0
                anchors.verticalCenter: parent.verticalCenter
                family: root.settings.iconFamily
                size: root.settings.iconSize
                text: audio.muted ? root.settings.iconVolumeOff : root.settings.iconVolumeMute
                color: root.settings.textColor
            }

            Glyph {
                visible: dnd.active
                anchors.verticalCenter: parent.verticalCenter
                family: root.settings.iconFamily
                size: root.settings.iconSize
                text: root.settings.iconDnd
                color: root.settings.textColor
            }

            // Bluetooth: the plain icon while it's on, the connected icon while a device is connected
            Glyph {
                visible: bt.radioOn && (!root.settings.bluetoothOnlyWhenConnected || bt.connected.length > 0)
                anchors.verticalCenter: parent.verticalCenter
                family: root.settings.iconFamily
                size: root.settings.iconSize
                text: bt.connected.length > 0 ? root.settings.iconBluetoothOn : root.settings.iconBluetooth
                color: root.settings.textColor
            }

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                family: root.settings.iconFamily
                size: root.settings.iconSize
                text: root.netIcon
                color: root.settings.textColor
            }

            Row {
                visible: power.available
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                BatteryGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    theme: root.theme
                    level: power.data.percent
                    charging: power.data.charging
                }

                // While charging, to the right of the battery
                Glyph {
                    visible: power.data.charging
                    anchors.verticalCenter: parent.verticalCenter
                    family: root.settings.iconFamily
                    size: 15
                    text: root.settings.iconBolt
                    color: root.theme.colors.success
                }
            }
        }

        MouseArea {
            id: bar_hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePopup()
        }
    }

    // ---- The Quick Settings panel ------------------------------------------------------------------------------

    BackdropPopup {
        id: popup

        // 0 while closed, 1 while open; the surface fades and grows with it
        property real reveal: 0

        width: root.settings.panelWidth
        height: root.pageHeight + 32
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
            if (!visible) {
                reveal = 0
                root.page = "main"
                root.joinSsid = ""
            }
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

            // ---- The panel ----
            Column {
                id: col

                visible: root.page === "main"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 12

                // Battery on the left, Settings and Lock on the right
                Item {
                    width: col.width
                    height: 40

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Glyph {
                            visible: power.available && power.data.charging
                            anchors.verticalCenter: parent.verticalCenter
                            family: root.settings.iconFamily
                            size: 18
                            text: root.settings.iconBolt
                            color: root.theme.colors.success
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.batteryText
                            color: root.theme.colors.text
                            font.pixelSize: 15
                            font.weight: Font.ExtraBold
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        RoundButton {
                            theme: root.theme
                            family: root.settings.iconFamily
                            icon: root.settings.iconSettings
                            onClicked: {
                                settingsProcess.run()
                                popup.close()
                            }
                        }

                        // Opens the Power page: lock, sign out, sleep, hibernate, restart, shut down
                        RoundButton {
                            theme: root.theme
                            family: root.settings.iconFamily
                            icon: root.settings.iconPower
                            onClicked: root.openPage("session")
                        }
                    }
                }

                Grid {
                    id: tiles

                    readonly property real tileWidth: (width - spacing) / 2

                    width: col.width
                    columns: 2
                    spacing: 8

                    Repeater {
                        model: root.settings.tiles

                        delegate: Tile {
                            required property string modelData

                            readonly property bool known: modelData === "internet" || modelData === "bluetooth"
                                || modelData === "dnd" || modelData === "darkTheme" || modelData === "energySaver"
                                || modelData === "powerProfile" || modelData === "wallpaper"

                            visible: known && (modelData !== "dnd" || dnd.available)
                            enabled: modelData !== "energySaver" || power.available
                            width: tiles.tileWidth
                            theme: root.theme
                            family: root.settings.iconFamily
                            hasSelector: modelData === "internet" || modelData === "bluetooth"
                                || modelData === "powerProfile" || modelData === "wallpaper"
                            chevron: (modelData === "powerProfile" || modelData === "wallpaper")
                                ? root.settings.iconChevron : ""
                            iconBackground: modelData === "internet" || modelData === "bluetooth"
                            iconToggles: modelData !== "powerProfile" && modelData !== "wallpaper"
                            icon: modelData === "internet" ? root.netIcon
                                : modelData === "bluetooth" ? (!bt.radioOn ? root.settings.iconBluetoothOff
                                    : bt.connected.length > 0 ? root.settings.iconBluetoothOn
                                    : root.settings.iconBluetooth)
                                : modelData === "dnd" ? root.settings.iconDnd
                                : modelData === "darkTheme" ? (winTheme.dark ? root.settings.iconDark
                                    : root.settings.iconLight)
                                : modelData === "energySaver" ? root.settings.iconEco
                                : modelData === "powerProfile" ? root.modeIcon(root.modeId)
                                : modelData === "wallpaper" ? root.settings.iconWallpaper : ""
                            title: modelData === "internet" ? "Internet"
                                : modelData === "bluetooth" ? "Bluetooth"
                                : modelData === "dnd" ? "Do Not Disturb"
                                : modelData === "darkTheme" ? "Dark theme"
                                : modelData === "energySaver" ? "Energy saver"
                                : modelData === "powerProfile" ? "Power profile"
                                : modelData === "wallpaper" ? "Wallpaper" : ""
                            subtitle: modelData === "internet" ? root.netText
                                : modelData === "bluetooth" ? root.btText
                                : modelData === "dnd" ? root.dndText
                                : modelData === "darkTheme" ? (winTheme.dark ? "On" : "Off")
                                : modelData === "energySaver" ? (!power.available ? "No battery"
                                    : !root.saverOn ? "Off" : power.data.pluggedIn ? "On battery only" : "On")
                                : modelData === "powerProfile" ? root.modeName(root.modeId)
                                : modelData === "wallpaper" ? (root.currentWallpaper >= 0
                                    && root.currentWallpaper < library.images.length
                                    ? library.images[root.currentWallpaper].name : "Choose") : ""
                            active: modelData === "internet" ? net.primary.kind !== "none"
                                : modelData === "bluetooth" ? bt.radioOn
                                : modelData === "dnd" ? dnd.active
                                : modelData === "darkTheme" ? winTheme.dark
                                : modelData === "energySaver" ? root.saverOn : false
                            onToggled: root.toggleTile(modelData)
                            onOpened: root.openTile(modelData)
                        }
                    }
                }

                Row {
                    width: col.width
                    spacing: 8

                    PillSlider {
                        width: parent.width - 96 - 2 * parent.spacing
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.volumeIcon
                        value: audio.volume
                        onMoved: v => audio.setVolume(v)
                    }

                    // Lit while muted
                    RoundButton {
                        size: 48
                        anchors.verticalCenter: parent.verticalCenter
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconVolumeOff
                        active: audio.muted
                        onClicked: audio.toggleMute()
                    }

                    // Opens the list of sound outputs
                    RoundButton {
                        size: 48
                        anchors.verticalCenter: parent.verticalCenter
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconSpeaker
                        onClicked: root.openPage("output")
                    }
                }

                PillSlider {
                    visible: screenLight.available
                    width: col.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    icon: root.settings.iconBrightness
                    value: screenLight.brightness
                    onMoved: v => screenLight.setBrightness(v)
                }

                // Only while something is playing
                MediaCard {
                    visible: media.available
                    width: col.width
                    theme: root.theme
                    player: media
                    family: root.settings.iconFamily
                    iconPrevious: root.settings.iconPrevious
                    iconNext: root.settings.iconNext
                    iconPlay: root.settings.iconPlay
                    iconPause: root.settings.iconPause
                    iconSwitch: root.settings.iconSwitch
                    iconNote: root.settings.iconNote
                    showTimes: root.settings.mediaShowTimes
                    artBlur: root.settings.mediaArtBlur
                    scrim: root.settings.mediaScrim
                }
            }

            // ---- Internet ----
            Column {
                id: internetPage

                visible: root.page === "internet"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 8

                PageHeader {
                    width: internetPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Internet"
                    subtitle: wifi.connecting ? "Connecting…" : wifi.scanning ? "Scanning…" : root.netText
                    onBack: root.page = "main"

                    RoundButton {
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconRefresh
                        onClicked: wifi.scan()
                    }

                    Toggle {
                        theme: root.theme
                        checked: wifi.enabled
                        onToggled: wifi.setEnabled(!wifi.enabled)
                    }
                }

                Label {
                    visible: !wifi.enabled || (!wifi.scanning && wifi.networks.count === 0)
                    width: internetPage.width
                    leftPadding: 12
                    topPadding: 8
                    bottomPadding: 8
                    text: !wifi.enabled ? "Wi-Fi is off" : "No networks found"
                    color: root.theme.colors.textSecondary
                }

                SmoothFlickable {
                    id: wifiScroll

                    visible: wifi.enabled
                    width: internetPage.width
                    height: Math.min(wifiList.implicitHeight, root.settings.listMaxHeight)
                    contentHeight: wifiList.implicitHeight

                    Column {
                        id: wifiList

                        width: wifiScroll.width
                        spacing: 2

                        Repeater {
                            model: wifi.networks

                            delegate: ListRow {
                                required property string ssid
                                required property bool hidden
                                required property int quality
                                required property bool secured
                                required property bool connected
                                required property bool known

                                width: wifiList.width
                                theme: root.theme
                                family: root.settings.iconFamily
                                enabled: ssid !== ""
                                icon: quality >= 67 ? root.settings.iconWifi
                                    : quality >= 34 ? root.settings.iconWifi2 : root.settings.iconWifi1
                                title: ssid === "" ? "Hidden network" : ssid
                                subtitle: wifi.connecting && wifi.connectingTo === ssid ? "Connecting…"
                                    : connected ? "Connected" : known ? "Saved" : secured ? "Secured" : "Open"
                                trailingIcon: connected ? root.settings.iconCheck
                                    : secured ? root.settings.iconLock : ""
                                selected: connected
                                onClicked: root.joinNetwork(ssid, secured, known, connected)
                            }
                        }
                    }
                }

                // The password of a new secured network. Windows keeps it after the first time.
                Rectangle {
                    visible: root.joinSsid !== ""
                    width: internetPage.width
                    height: 56
                    radius: 28
                    color: root.theme.colors.control

                    onVisibleChanged: {
                        if (visible) {
                            passwordField.text = ""
                            passwordField.forceActiveFocus()
                        }
                    }

                    TextField {
                        id: passwordField

                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.right: joinButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        echoMode: TextInput.Password
                        placeholderText: "Password for " + root.joinSsid
                        placeholderTextColor: root.theme.colors.textTertiary
                        color: root.theme.colors.text
                        background: Item {}
                        onAccepted: root.submitPassword(text)
                    }

                    RoundButton {
                        id: joinButton

                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        active: true
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconCheck
                        onClicked: root.submitPassword(passwordField.text)
                    }
                }

                Label {
                    visible: wifi.error !== ""
                    width: internetPage.width
                    leftPadding: 12
                    wrapMode: Text.Wrap
                    text: wifi.error
                    color: root.theme.colors.critical
                    font.pixelSize: 12
                }
            }

            // ---- Bluetooth ----
            Column {
                id: bluetoothPage

                visible: root.page === "bluetooth"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 8

                PageHeader {
                    width: bluetoothPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Bluetooth"
                    subtitle: bt.busy ? "Working…" : root.btText
                    onBack: root.page = "main"

                    // Looks for devices that aren't paired yet
                    RoundButton {
                        enabled: bt.radioOn
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconRefresh
                        onClicked: bt.scan()
                    }

                    Toggle {
                        theme: root.theme
                        checked: bt.radioOn
                        onToggled: bt.setRadio(!bt.radioOn)
                    }
                }

                Label {
                    visible: !bt.radioOn || (bt.devices.count === 0 && bt.nearby.count === 0)
                    width: bluetoothPage.width
                    leftPadding: 12
                    topPadding: 8
                    bottomPadding: 8
                    text: !bt.radioOn ? "Bluetooth is off" : "No devices. Use refresh to look for nearby ones."
                    wrapMode: Text.Wrap
                    color: root.theme.colors.textSecondary
                }

                SmoothFlickable {
                    id: bluetoothScroll

                    visible: bt.radioOn
                    width: bluetoothPage.width
                    height: Math.min(bluetoothList.implicitHeight, root.settings.listMaxHeight)
                    contentHeight: bluetoothList.implicitHeight

                    Column {
                        id: bluetoothList

                        width: bluetoothScroll.width
                        spacing: 2

                        SectionLabel {
                            visible: bt.devices.count > 0
                            theme: root.theme
                            text: "Devices"
                        }

                        Repeater {
                            model: bt.devices

                            delegate: BluetoothRow {
                                width: bluetoothList.width
                                theme: root.theme
                                family: root.settings.iconFamily
                                enabled: canConnect
                                icon: root.bluetoothKindIcon(kind)
                                title: name
                                subtitle: root.bluetoothSubtitle(address, connected, battery)
                                trailingIcon: connected ? root.settings.iconCheck : ""
                                selected: connected
                                onClicked: root.toggleDevice(address, connected, canConnect)
                            }
                        }

                        SectionLabel {
                            visible: bt.nearby.count > 0
                            theme: root.theme
                            text: "Nearby"
                        }

                        Repeater {
                            model: bt.nearby

                            delegate: BluetoothRow {
                                width: bluetoothList.width
                                theme: root.theme
                                family: root.settings.iconFamily
                                enabled: canConnect
                                icon: root.bluetoothKindIcon(kind)
                                title: name
                                subtitle: bt.pending === address ? "Connecting…" : "Tap to pair"
                                selected: false
                                onClicked: root.toggleDevice(address, connected, canConnect)
                            }
                        }
                    }
                }

                Label {
                    visible: bt.error !== ""
                    width: bluetoothPage.width
                    leftPadding: 12
                    wrapMode: Text.Wrap
                    text: bt.error
                    color: root.theme.colors.critical
                    font.pixelSize: 12
                }
            }

            // ---- Power profile ----
            Column {
                id: powerPage

                visible: root.page === "power"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 4

                PageHeader {
                    width: powerPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Power profile"
                    subtitle: root.powerSource === "dc" ? "On battery" : "Plugged in"
                    onBack: root.page = "main"
                }

                SectionLabel {
                    theme: root.theme
                    text: "Power mode"
                }

                Repeater {
                    model: PowerModes.modes

                    delegate: ListRow {
                        required property var modelData

                        width: powerPage.width
                        theme: root.theme
                        family: root.settings.iconFamily
                        enabled: PowerModes.supported
                        icon: root.modeIcon(modelData.id)
                        title: modelData.name
                        trailingIcon: selected ? root.settings.iconCheck : ""
                        selected: modelData.id === root.modeId
                        onClicked: PowerModes.setMode(modelData.id, root.powerSource)
                    }
                }

                Label {
                    visible: !PowerModes.supported
                    width: powerPage.width
                    leftPadding: 12
                    bottomPadding: 6
                    wrapMode: Text.Wrap
                    text: "Power modes need a Balanced power plan."
                    color: root.theme.colors.textSecondary
                    font.pixelSize: 12
                }

                // Only when Windows has more than one plan
                SectionLabel {
                    visible: PowerPlans.plans.length > 1
                    theme: root.theme
                    text: "Power plan"
                }

                Repeater {
                    model: PowerPlans.plans.length > 1 ? PowerPlans.plans : []

                    delegate: ListRow {
                        required property var modelData

                        width: powerPage.width
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconPlan
                        title: modelData.name
                        trailingIcon: selected ? root.settings.iconCheck : ""
                        selected: modelData.id === PowerPlans.activeId
                        onClicked: PowerPlans.selectPlan(modelData.id)
                    }
                }

                Label {
                    visible: PowerModes.error !== "" || PowerPlans.error !== ""
                    width: powerPage.width
                    leftPadding: 12
                    wrapMode: Text.Wrap
                    text: PowerModes.error !== "" ? PowerModes.error : PowerPlans.error
                    color: root.theme.colors.critical
                    font.pixelSize: 12
                }
            }

            // ---- Sound output ----
            Column {
                id: outputPage

                visible: root.page === "output"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 8

                PageHeader {
                    width: outputPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Sound output"
                    subtitle: audio.deviceName
                    onBack: root.page = "main"

                    RoundButton {
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconRefresh
                        onClicked: audio.refreshApps()
                    }
                }

                SmoothFlickable {
                    id: outputScroll

                    width: outputPage.width
                    height: Math.min(outputList.implicitHeight, root.settings.listMaxHeight)
                    contentHeight: outputList.implicitHeight

                    Column {
                        id: outputList

                        width: outputScroll.width
                        spacing: 4

                        SectionLabel {
                            visible: audio.apps.length > 0
                            theme: root.theme
                            text: "Output device"
                        }

                        Repeater {
                            model: audio.devices

                            delegate: ListRow {
                                required property var modelData

                                width: outputList.width
                                theme: root.theme
                                family: root.settings.iconFamily
                                icon: root.settings.iconSpeaker
                                title: modelData.name
                                trailingIcon: selected ? root.settings.iconCheck : ""
                                selected: modelData.current
                                onClicked: audio.setDevice(modelData.id)
                            }
                        }

                        SectionLabel {
                            visible: audio.apps.length > 0
                            theme: root.theme
                            text: "App volume"
                        }

                        Repeater {
                            model: audio.apps

                            delegate: Item {
                                id: appRow

                                required property var modelData
                                property int currentVolume: modelData.volume
                                property bool currentMuted: modelData.muted

                                onModelDataChanged: {
                                    currentVolume = modelData.volume
                                    currentMuted = modelData.muted
                                }

                                width: outputList.width
                                implicitHeight: appCol.implicitHeight + 8

                                Column {
                                    id: appCol

                                    x: 6
                                    y: 4
                                    width: parent.width - 12
                                    spacing: 4

                                    Item {
                                        width: appCol.width
                                        height: 28

                                        Image {
                                            id: appIcon

                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 20
                                            height: 20
                                            visible: appRow.modelData.icon !== ""
                                            source: appRow.modelData.icon
                                            sourceSize: Qt.size(40, 40)
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            asynchronous: true
                                            opacity: appRow.currentMuted ? 0.5 : 1
                                        }

                                        Glyph {
                                            visible: appRow.modelData.icon === ""
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 20
                                            family: root.settings.iconFamily
                                            size: 18
                                            text: root.settings.iconSpeaker
                                            color: root.theme.colors.textSecondary
                                            opacity: appRow.currentMuted ? 0.5 : 1
                                        }

                                        Label {
                                            anchors.left: appIcon.right
                                            anchors.leftMargin: 10
                                            anchors.right: appPercent.left
                                            anchors.rightMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: appRow.modelData.name
                                            elide: Text.ElideRight
                                            color: appRow.currentMuted
                                                ? root.theme.colors.textSecondary : root.theme.colors.text
                                            font.pixelSize: 13
                                            font.weight: Font.ExtraBold
                                        }

                                        Label {
                                            id: appPercent

                                            anchors.right: appMute.left
                                            anchors.rightMargin: 4
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: appRow.currentMuted ? "Muted"
                                                : Math.round(appSlider.shown) + "%"
                                            color: root.theme.colors.textSecondary
                                            font.pixelSize: 12
                                        }

                                        PlainButton {
                                            id: appMute

                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            size: 28
                                            theme: root.theme
                                            family: root.settings.iconFamily
                                            icon: appRow.currentMuted ? root.settings.iconVolumeOff
                                                : appRow.currentVolume === 0 ? root.settings.iconVolumeMute
                                                : appRow.currentVolume < 50 ? root.settings.iconVolumeDown
                                                : root.settings.iconVolumeUp
                                            color: appRow.currentMuted
                                                ? root.theme.colors.textSecondary : root.theme.colors.text
                                            onClicked: {
                                                appRow.currentMuted = !appRow.currentMuted
                                                audio.setAppMuted(appRow.modelData.key, appRow.currentMuted)
                                            }
                                        }
                                    }

                                    PillSlider {
                                        id: appSlider

                                        width: appCol.width
                                        trackHeight: 32
                                        outerRadius: 11
                                        theme: root.theme
                                        value: appRow.currentVolume
                                        opacity: appRow.currentMuted ? 0.5 : 1
                                        onMoved: v => {
                                            const rounded = Math.round(v)
                                            appRow.currentVolume = rounded
                                            audio.setAppVolume(appRow.modelData.key, rounded)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Power ----
            Column {
                id: sessionPage

                visible: root.page === "session"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 4

                PageHeader {
                    width: sessionPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Power"
                    subtitle: root.uptimeText(session.uptime)
                    onBack: root.page = "main"
                }

                // Who's signed in
                Item {
                    width: sessionPage.width
                    height: 72

                    Avatar {
                        id: accountPicture

                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 52
                        height: 52
                        theme: root.theme
                        family: root.settings.iconFamily
                        source: session.avatar
                        fallbackIcon: root.settings.iconPerson
                    }

                    Column {
                        anchors.left: accountPicture.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Label {
                            width: parent.width
                            text: session.userName
                            elide: Text.ElideRight
                            color: root.theme.colors.text
                            font.pixelSize: 17
                            font.weight: Font.ExtraBold
                        }

                        Label {
                            width: parent.width
                            text: session.email !== "" ? session.email : session.accountType
                            elide: Text.ElideRight
                            color: root.theme.colors.textSecondary
                            font.pixelSize: 13
                        }
                    }
                }

                Repeater {
                    model: root.sessionActions

                    delegate: ListRow {
                        required property var modelData

                        width: sessionPage.width
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: modelData.icon
                        title: modelData.title
                        subtitle: selected ? "Tap again to confirm" : ""
                        selected: root.confirmAction === modelData.action
                        onClicked: root.runSession(modelData)
                    }
                }
            }

            // ---- Wallpaper ----
            Column {
                id: wallpaperPage

                visible: root.page === "wallpaper"
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 8

                PageHeader {
                    width: wallpaperPage.width
                    theme: root.theme
                    family: root.settings.iconFamily
                    backIcon: root.settings.iconBack
                    title: "Wallpaper"
                    subtitle: library.scanning ? "Reading the folders…"
                        : library.images.length + (library.images.length === 1 ? " image" : " images")
                    onBack: root.page = "main"

                    // A random one
                    RoundButton {
                        enabled: library.images.length > 0
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconShuffle
                        onClicked: library.setRandomWallpaper()
                    }

                    // Reads the folders again
                    RoundButton {
                        theme: root.theme
                        family: root.settings.iconFamily
                        icon: root.settings.iconRefresh
                        onClicked: library.refresh()
                    }
                }

                Label {
                    visible: !library.scanning && library.images.length === 0
                    width: wallpaperPage.width
                    leftPadding: 12
                    topPadding: 8
                    bottomPadding: 8
                    wrapMode: Text.Wrap
                    text: "No images found in " + (root.settings.wallpaperFolders.length > 0
                        ? root.settings.wallpaperFolders.join(", ") : "your Pictures folder")
                    color: root.theme.colors.textSecondary
                }

                // The scrolling area reaches 6 pixels past the grid on every side, so the rings around the
                // thumbnails at its edges aren't cut off
                Item {
                    id: wallpaperArea

                    visible: library.images.length > 0
                    width: wallpaperPage.width
                    height: Math.min(wallpaperGrid.implicitHeight + 12, root.settings.wallpaperMaxHeight)

                    SmoothFlickable {
                        id: wallpaperScroll

                        x: -6
                        width: parent.width + 12
                        height: parent.height
                        contentHeight: wallpaperGrid.implicitHeight + 12
                        wheelStep: 96
                        clipRadius: 14
                        clipHorizontalMargin: 6

                        Flow {
                            id: wallpaperGrid

                            readonly property real tileWidth: (wallpaperArea.width
                                - (root.settings.wallpaperColumns - 1) * spacing) / root.settings.wallpaperColumns

                            x: 6
                            y: 6
                            width: wallpaperArea.width
                            spacing: 8

                            Repeater {
                                model: library.images

                                delegate: ThumbTile {
                                    required property var modelData
                                    required property int index

                                    width: wallpaperGrid.tileWidth
                                    height: root.settings.wallpaperThumbHeight
                                    theme: root.theme
                                    family: root.settings.iconFamily
                                    checkIcon: root.settings.iconCheck
                                    path: modelData.path
                                    selected: index === root.currentWallpaper
                                    onClicked: library.setWallpaper(modelData.path)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
