// Monochrome Volume On-Screen Display (OSD)
// Trigger via: qs ipc call osd volume  (or direct showVolume(pct, muted))

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: osdScope

    property bool shown: false
    property int volumePercent: 0
    property bool muted: false

    function showVolume(pct, isMuted) {
        volumePercent = Math.max(0, Math.min(100, pct))
        muted = isMuted
        shown = true
        hideTimer.restart()
    }

    function pollAndShow() {
        osdVolProc.running = false
        osdVolProc.running = true
    }

    Process {
        id: osdVolProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                const m = out.match(/Volume:\s*([0-9.]+)/)
                const pct = m ? Math.round(parseFloat(m[1]) * 100) : osdScope.volumePercent
                const isMuted = out.includes("[MUTED]")
                osdScope.showVolume(pct, isMuted)
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: osdScope.shown = false
    }

    IpcHandler {
        target: "osd"

        function volume(): void { osdScope.pollAndShow() }
    }

    PanelWindow {
        id: osdWin
        visible: osdScope.shown || osdCard.opacity > 0.01

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-osd"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}

        anchors {
            bottom: true
        }
        margins.bottom: 64

        implicitWidth: 264
        implicitHeight: 44
        color: "transparent"

        Rectangle {
            id: osdCard
            anchors.fill: parent
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"
            opacity: osdScope.shown ? 1.0 : 0.0

            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Text {
                    text: osdScope.muted
                        ? ""
                        : (osdScope.volumePercent === 0 ? "" : (osdScope.volumePercent < 50 ? "" : ""))
                    color: osdScope.muted ? Theme.muted : Theme.fgBright
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    Layout.preferredWidth: 18
                }

                // Monochrome progress bar
                Rectangle {
                    Layout.fillWidth: true
                    height: 5
                    color: "#2a2a2a"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * (osdScope.muted ? 0 : osdScope.volumePercent / 100.0)
                        color: osdScope.muted ? Theme.muted : Theme.accent

                        Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    text: osdScope.muted ? "MUTE" : `${osdScope.volumePercent}%`
                    color: osdScope.muted ? Theme.muted : Theme.fgBright
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: 36
                }
            }
        }
    }
}
