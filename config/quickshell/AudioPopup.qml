// Native Quickshell Audio Slider & Now Playing Media Popout
// Triggered by clicking the speaker icon on the bar or `qs ipc call audio toggle`

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: audioScope

    property bool isOpen: false
    property int volumePercent: 100
    property bool muted: false

    // Media player state via playerctl
    property bool hasPlayer: false
    property string playerName: ""
    property string playerStatus: ""
    property string trackTitle: ""
    property string trackArtist: ""

    signal opened()
    signal volumeChangedExternally()

    function refreshAll() {
        volGetProc.running = false
        volGetProc.running = true
        mediaProc.running = false
        mediaProc.running = true
    }

    function open() {
        isOpen = true
        opened()
        refreshAll()
        focusTimer.restart()
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen) close()
        else open()
    }

    function setVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        volumePercent = clamped
        if (muted && clamped > 0) {
            muted = false
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
        }
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", `${clamped}%`])
        volumeChangedExternally()
    }

    function toggleMute() {
        muted = !muted
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
        volumeChangedExternally()
    }

    function mediaCmd(cmd) {
        Quickshell.execDetached(["playerctl", cmd])
        mediaRefreshDelay.restart()
    }

    Process {
        id: volGetProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                const m = out.match(/Volume:\s*([0-9.]+)/)
                if (m) audioScope.volumePercent = Math.round(parseFloat(m[1]) * 100)
                audioScope.muted = out.includes("[MUTED]")
            }
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", "playerctl metadata --format '{{playerName}}||{{status}}||{{title}}||{{artist}}' 2>/dev/null | head -n 1 || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) {
                    audioScope.hasPlayer = false
                    audioScope.playerName = ""
                    audioScope.playerStatus = ""
                    audioScope.trackTitle = ""
                    audioScope.trackArtist = ""
                    return
                }
                const parts = line.split("||")
                audioScope.hasPlayer = true
                audioScope.playerName = (parts[0] || "").trim()
                audioScope.playerStatus = (parts[1] || "").trim()
                audioScope.trackTitle = (parts[2] || "Unknown Track").trim()
                audioScope.trackArtist = (parts[3] || "").trim()
            }
        }
    }

    Timer {
        id: mediaRefreshDelay
        interval: 200
        onTriggered: audioScope.refreshAll()
    }

    Timer {
        interval: 1800
        running: audioScope.isOpen
        repeat: true
        onTriggered: audioScope.refreshAll()
    }

    IpcHandler {
        target: "audio"
        function toggle(): void { audioScope.toggle() }
        function open(): void   { audioScope.open() }
        function close(): void  { audioScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: audioCard.forceActiveFocus()
    }

    PanelWindow {
        visible: audioScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: audioScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-audio"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        MouseArea {
            anchors.fill: parent
            onClicked: audioScope.close()
        }

        Rectangle {
            id: audioCard
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: Theme.barHeight + 8
            width: 320
            height: audioScope.hasPlayer ? 228 : 148
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"
            focus: audioScope.isOpen

            Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Keys.onEscapePressed: audioScope.close()
            Keys.onLeftPressed: audioScope.setVolume(audioScope.volumePercent - 5)
            Keys.onRightPressed: audioScope.setVolume(audioScope.volumePercent + 5)
            Keys.onSpacePressed: audioScope.mediaCmd("play-pause")

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                // Header
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    color: "#111111"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14

                        Text {
                            text: "  Audio"
                            color: Theme.fgBright
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: audioScope.muted ? "MUTED" : `${audioScope.volumePercent}%`
                            color: audioScope.muted ? Theme.danger : Theme.fgBright
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.border
                    }
                }

                // Volume Slider section
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 74

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        // Mute toggle button
                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            color: muteMouse.containsMouse ? "#242424" : "#1b1b1b"
                            border.width: 1
                            border.color: audioScope.muted ? Theme.danger : Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: audioScope.muted
                                    ? ""
                                    : (audioScope.volumePercent === 0 ? "" : (audioScope.volumePercent < 50 ? "" : ""))
                                color: audioScope.muted ? Theme.danger : Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                            }

                            MouseArea {
                                id: muteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: audioScope.toggleMute()
                            }
                        }

                        // Interactive slider track
                        Item {
                            id: sliderTrack
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 6
                                color: "#262626"

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: parent.width * (audioScope.muted ? 0 : audioScope.volumePercent / 100.0)
                                    color: audioScope.muted ? Theme.muted : Theme.accent
                                }
                            }

                            // Crisp slider thumb
                            Rectangle {
                                x: Math.max(0, Math.min(parent.width - width,
                                    parent.width * (audioScope.muted ? 0 : audioScope.volumePercent / 100.0) - width / 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 10
                                height: 16
                                color: Theme.fgBright
                                border.width: 1
                                border.color: Theme.bg
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function updateFromX(mx) {
                                    const ratio = Math.max(0, Math.min(1, mx / width))
                                    audioScope.setVolume(ratio * 100)
                                }
                                onPressed: (mouse) => updateFromX(mouse.x)
                                onPositionChanged: (mouse) => {
                                    if (pressed) updateFromX(mouse.x)
                                }
                                onWheel: (wheel) => {
                                    const step = wheel.angleDelta.y > 0 ? 5 : -5
                                    audioScope.setVolume(audioScope.volumePercent + step)
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.border
                        visible: audioScope.hasPlayer
                    }
                }

                // Now Playing Media section (shown when playerctl reports active media)
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: audioScope.hasPlayer

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: audioScope.trackTitle
                                color: Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: audioScope.trackArtist
                                    ? `${audioScope.trackArtist}  ·  ${audioScope.playerName}`
                                    : audioScope.playerName
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }

                        // Transport controls
                        RowLayout {
                            spacing: 6

                            Rectangle {
                                width: 28; height: 28
                                color: prevM.containsMouse ? "#242424" : "#1b1b1b"
                                border.width: 1; border.color: Theme.border
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒮"
                                    color: prevM.containsMouse ? Theme.fgBright : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: prevM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: audioScope.mediaCmd("previous")
                                }
                            }

                            Rectangle {
                                width: 30; height: 28
                                color: playM.containsMouse ? Theme.fgBright : "#262626"
                                border.width: 1; border.color: "#99e4e4e7"
                                Text {
                                    anchors.centerIn: parent
                                    text: audioScope.playerStatus === "Playing" ? "󰏤" : "󰐊"
                                    color: playM.containsMouse ? Theme.bg : Theme.fgBright
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    id: playM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: audioScope.mediaCmd("play-pause")
                                }
                            }

                            Rectangle {
                                width: 28; height: 28
                                color: nextM.containsMouse ? "#242424" : "#1b1b1b"
                                border.width: 1; border.color: Theme.border
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒭"
                                    color: nextM.containsMouse ? Theme.fgBright : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: nextM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: audioScope.mediaCmd("next")
                                }
                            }
                        }
                    }
                }

                // Footer: Open pavucontrol
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    color: mixerMouse.containsMouse ? "#242424" : "#111111"

                    Behavior on color { ColorAnimation { duration: 100 } }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 1
                        color: Theme.border
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14

                        Text {
                            text: "Audio Mixer (pavucontrol)"
                            color: mixerMouse.containsMouse ? Theme.fgBright : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "↗"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: mixerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            audioScope.close()
                            Launch.run(["pavucontrol"], { description: "PulseAudio Volume Control" })
                        }
                    }
                }
            }
        }
    }
}
