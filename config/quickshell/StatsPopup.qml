// Live Hardware Telemetry Popout (CPU, RAM, RTX 3060, Disk + Launch btop)
// Only polls while open — zero idle overhead when closed!

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: statsScope

    property bool isOpen: false
    signal opened()

    property int cpuPct: 0
    property int cpuTemp: 0
    property string memUsed: "0.0"
    property string memTotal: "31.0"
    property int memPct: 0
    property int gpuPct: 0
    property int gpuTemp: 0
    property string gpuVramUsed: "0.0"
    property string gpuVramTotal: "12"
    property int gpuVramPct: 0
    property string gpuPower: "0"
    property string diskUsed: "0"
    property string diskTotal: "234"
    property string diskFree: "0.0"
    property int diskPct: 0

    function refresh() {
        statsProc.running = false
        statsProc.running = true
    }

    function open() {
        isOpen = true
        opened()
        refresh()
        focusTimer.restart()
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen) close()
        else open()
    }

    function openBtop() {
        close()
        Launch.run(["ghostty", "--class=com.hypr.btop", "-e", "btop"], { description: "btop" })
    }

    Process {
        id: statsProc
        command: ["sh", "-c", "$HOME/.config/quickshell/scripts/sys-stats.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim())
                    statsScope.cpuPct = d.cpu_pct || 0
                    statsScope.cpuTemp = d.cpu_temp || 0
                    statsScope.memUsed = d.mem_used || "0.0"
                    statsScope.memTotal = d.mem_total || "31.0"
                    statsScope.memPct = d.mem_pct || 0
                    statsScope.gpuPct = d.gpu_pct || 0
                    statsScope.gpuTemp = d.gpu_temp || 0
                    statsScope.gpuVramUsed = d.gpu_vram_used || "0.0"
                    statsScope.gpuVramTotal = d.gpu_vram_total || "12"
                    statsScope.gpuVramPct = d.gpu_vram_pct || 0
                    statsScope.gpuPower = d.gpu_power || "0"
                    statsScope.diskUsed = d.disk_used || "0"
                    statsScope.diskTotal = d.disk_total || "234"
                    statsScope.diskFree = d.disk_free || "0.0"
                    statsScope.diskPct = d.disk_pct || 0
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 2000
        running: statsScope.isOpen
        repeat: true
        onTriggered: statsScope.refresh()
    }

    IpcHandler {
        target: "stats"
        function toggle(): void { statsScope.toggle() }
        function open(): void   { statsScope.open() }
        function close(): void  { statsScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: statsCard.forceActiveFocus()
    }

    PanelWindow {
        visible: statsScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: statsScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-stats"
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
            onClicked: statsScope.close()
        }

        Rectangle {
            id: statsCard
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: Theme.barHeight + 8
            width: 320
            height: 286
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"
            focus: statsScope.isOpen

            Keys.onEscapePressed: statsScope.close()
            Keys.onReturnPressed: statsScope.openBtop()
            Keys.onEnterPressed: statsScope.openBtop()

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
                            text: "󰍛  System"
                            color: Theme.fgBright
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "coffee-machine"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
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

                // Telemetry rows
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 14
                    spacing: 14

                    // CPU
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "  CPU"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: `${statsScope.cpuPct}%  ·  ${statsScope.cpuTemp}°C`
                                color: statsScope.cpuTemp >= 80 ? Theme.danger : Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 4
                            color: "#262626"
                            Rectangle {
                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                width: parent.width * Math.min(1.0, statsScope.cpuPct / 100.0)
                                color: statsScope.cpuPct >= 85 ? Theme.danger : Theme.accent
                                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    // RAM
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "  RAM"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: `${statsScope.memUsed} / ${statsScope.memTotal} GiB (${statsScope.memPct}%)`
                                color: Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 4
                            color: "#262626"
                            Rectangle {
                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                width: parent.width * Math.min(1.0, statsScope.memPct / 100.0)
                                color: statsScope.memPct >= 85 ? Theme.danger : Theme.accent
                                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    // RTX 3060 GPU
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰢮  RTX 3060"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: `${statsScope.gpuPct}%  ·  ${statsScope.gpuTemp}°C  ·  ${statsScope.gpuPower}W`
                                color: statsScope.gpuTemp >= 80 ? Theme.danger : Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 4
                            color: "#262626"
                            Rectangle {
                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                width: parent.width * Math.min(1.0, statsScope.gpuPct / 100.0)
                                color: statsScope.gpuTemp >= 80 ? Theme.danger : Theme.accent
                                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                            }
                        }

                        Text {
                            text: `VRAM: ${statsScope.gpuVramUsed} / ${statsScope.gpuVramTotal} GiB (${statsScope.gpuVramPct}%)`
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    // Root Disk
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰋊  Disk (/)"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: `${statsScope.diskFree} GiB free (${statsScope.diskPct}%)`
                                color: statsScope.diskPct >= 90 ? Theme.danger : Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 4
                            color: "#262626"
                            Rectangle {
                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                width: parent.width * Math.min(1.0, statsScope.diskPct / 100.0)
                                color: statsScope.diskPct >= 90 ? Theme.danger : Theme.accent
                                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }

                // Footer: Open btop button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    color: btopBtnMouse.containsMouse ? "#242424" : "#111111"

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
                            text: "Open btop"
                            color: btopBtnMouse.containsMouse ? Theme.fgBright : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "↵"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: btopBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: statsScope.openBtop()
                    }
                }
            }
        }
    }
}
