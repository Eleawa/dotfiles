// Native Quickshell Power Menu overlay
// Toggle via: qs ipc call power toggle

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: powerScope

    property bool isOpen: false
    property int selectedIndex: 0
    signal opened()

    readonly property var actions: [
        { icon: "󰌾", label: "Lock",     key: "L", danger: false, cmd: ["hyprlock"] },
        { icon: "󰤄", label: "Suspend",  key: "S", danger: false, cmd: ["systemctl", "suspend"] },
        { icon: "󰍃", label: "Logout",   key: "E", danger: false, cmd: ["hyprshutdown", "-t", "Logging out..."] },
        { icon: "󰜉", label: "Reboot",   key: "R", danger: true,  cmd: ["hyprshutdown", "-t", "Rebooting...", "-p", "systemctl reboot"] },
        { icon: "⏻", label: "Shutdown", key: "P", danger: true,  cmd: ["hyprshutdown", "-t", "Shutting down...", "-p", "systemctl poweroff"] }
    ]

    function open() {
        selectedIndex = 0
        isOpen = true
        opened()
        focusTimer.restart()
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen) close()
        else open()
    }

    function trigger(index) {
        const item = actions[index]
        if (!item) return
        close()
        Launch.run(item.cmd, { description: item.label })
    }

    IpcHandler {
        target: "power"

        function toggle(): void { powerScope.toggle() }
        function open(): void   { powerScope.open() }
        function close(): void  { powerScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: keyCatcher.forceActiveFocus()
    }

    PanelWindow {
        id: overlay
        visible: powerScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: powerScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-power"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        // Dimmed backdrop — click outside to cancel
        Rectangle {
            anchors.fill: parent
            color: "#73000000"

            MouseArea {
                anchors.fill: parent
                onClicked: powerScope.close()
            }
        }

        // Centered power menu card
        Rectangle {
            id: keyCatcher
            anchors.centerIn: parent
            width: 520
            height: 158
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"
            focus: powerScope.isOpen

            Keys.onEscapePressed: powerScope.close()
            Keys.onLeftPressed: powerScope.selectedIndex = (powerScope.selectedIndex + powerScope.actions.length - 1) % powerScope.actions.length
            Keys.onRightPressed: powerScope.selectedIndex = (powerScope.selectedIndex + 1) % powerScope.actions.length
            Keys.onTabPressed: powerScope.selectedIndex = (powerScope.selectedIndex + 1) % powerScope.actions.length
            Keys.onBacktabPressed: powerScope.selectedIndex = (powerScope.selectedIndex + powerScope.actions.length - 1) % powerScope.actions.length
            Keys.onReturnPressed: powerScope.trigger(powerScope.selectedIndex)
            Keys.onEnterPressed: powerScope.trigger(powerScope.selectedIndex)
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_L) { powerScope.trigger(0); event.accepted = true }
                else if (event.key === Qt.Key_S) { powerScope.trigger(1); event.accepted = true }
                else if (event.key === Qt.Key_E) { powerScope.trigger(2); event.accepted = true }
                else if (event.key === Qt.Key_R) { powerScope.trigger(3); event.accepted = true }
                else if (event.key === Qt.Key_P) { powerScope.trigger(4); event.accepted = true }
                else if (event.key === Qt.Key_H) { powerScope.selectedIndex = (powerScope.selectedIndex + powerScope.actions.length - 1) % powerScope.actions.length; event.accepted = true }
            }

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
                    Layout.preferredHeight: 34
                    color: "#111111"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14

                        Text {
                            text: "Power"
                            color: Theme.fgBright
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "←→ Select   ↵ Confirm   Esc Cancel"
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

                // 5 action tiles
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 10
                    spacing: 8

                    Repeater {
                        model: powerScope.actions

                        Rectangle {
                            id: tile
                            required property var modelData
                            required property int index

                            readonly property bool active: index === powerScope.selectedIndex || tileMouse.containsMouse

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: active ? "#242424" : "#1b1b1b"
                            border.width: 1
                            border.color: active
                                ? (modelData.danger ? Theme.danger : "#99e4e4e7")
                                : Theme.border

                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on border.color { ColorAnimation { duration: 100 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.modelData.icon
                                    color: tile.active
                                        ? (tile.modelData.danger ? Theme.danger : Theme.fgBright)
                                        : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 22
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.modelData.label
                                    color: tile.active ? Theme.fgBright : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: tile.active
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: `[${tile.modelData.key}]`
                                    color: Theme.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: powerScope.selectedIndex = tile.index
                                onClicked: powerScope.trigger(tile.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
