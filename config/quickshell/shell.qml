// Minimal starter Quickshell bar — edits hot-reload automatically on save!
// Docs: https://quickshell.org/docs/v0.3.2/

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root

    // Overlays & popouts (mutually exclusive so only one modal opens at a time)
    function closeAllPopups(except) {
        if (except !== launcher)       launcher.close()
        if (except !== powerMenu)      powerMenu.close()
        if (except !== calendarPopup)  calendarPopup.close()
        if (except !== statsPopup)     statsPopup.close()
        if (except !== audioPopup)     audioPopup.close()
        if (except !== clipboardPopup) clipboardPopup.close()
    }

    Launcher {
        id: launcher
        onOpened: root.closeAllPopups(launcher)
    }

    PowerMenu {
        id: powerMenu
        onOpened: root.closeAllPopups(powerMenu)
    }

    CalendarPopup {
        id: calendarPopup
        onOpened: root.closeAllPopups(calendarPopup)
    }

    StatsPopup {
        id: statsPopup
        onOpened: root.closeAllPopups(statsPopup)
    }

    AudioPopup {
        id: audioPopup
        onOpened: root.closeAllPopups(audioPopup)
        onVolumeChangedExternally: root.refreshVolume()
    }

    ClipboardPopup {
        id: clipboardPopup
        onOpened: root.closeAllPopups(clipboardPopup)
    }

    VolumeOsd {
        id: volumeOsd
    }

    // Night Light state (hyprsunset)
    property bool nightLightOn: false

    function refreshNightLight() {
        nlStatusProc.running = false
        nlStatusProc.running = true
    }

    function toggleNightLight() {
        nlToggleProc.running = false
        nlToggleProc.running = true
    }

    Process {
        id: nlStatusProc
        command: ["sh", "-c", "$HOME/.config/quickshell/scripts/nightlight.sh status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.nightLightOn = (text.trim() === "on")
        }
    }

    Process {
        id: nlToggleProc
        command: ["sh", "-c", "$HOME/.config/quickshell/scripts/nightlight.sh toggle"]
        stdout: StdioCollector {
            onStreamFinished: root.nightLightOn = (text.trim() === "on")
        }
    }

    IpcHandler {
        target: "nightlight"
        function toggle(): void { root.toggleNightLight() }
    }

    // Live system clock (updates every minute, zero shell polling)
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Track keyboard layout (zero-polling via Hyprland activelayout IPC event)
    property string kbLayout: "US"
    property string mainKeyboard: "current"

    function shortLayout(name) {
        const lower = (name || "").toLowerCase()
        if (lower.includes("arabic")) return "AR"
        if (lower.includes("english")) return "US"
        return (name || "??").slice(0, 2).toUpperCase()
    }

    Process {
        id: kbInitProc
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    const kbs = data.keyboards || []
                    const kb = kbs.find(k => k.main) || kbs[0]
                    if (kb) {
                        root.mainKeyboard = kb.name || "current"
                        root.kbLayout = root.shortLayout(kb.active_keymap)
                    }
                } catch (e) {}
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const idx = event.data.indexOf(",")
                if (idx !== -1) {
                    const layoutName = event.data.slice(idx + 1)
                    root.kbLayout = root.shortLayout(layoutName)
                }
            }
        }
    }

    // Track audio volume / mute via wpctl
    property int volumePercent: 100
    property bool volumeMuted: false

    function refreshVolume() {
        volProc.running = true
    }

    Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                const m = out.match(/Volume:\s*([0-9.]+)/)
                if (m) root.volumePercent = Math.round(parseFloat(m[1]) * 100)
                root.volumeMuted = out.includes("[MUTED]")
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refreshVolume()
    }

    // Spawn one bar per connected monitor
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: Theme.barHeight
            color: Theme.bg

            property bool showFullDate: false

            // Helper: switch workspace (supports Hyprland 0.57+ Lua & legacy)
            function focusWorkspace(wsId) {
                if (Hyprland.usingLua) {
                    Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsId} })`)
                } else {
                    Hyprland.dispatch(`workspace ${wsId}`)
                }
            }

            // Helper: check if workspace ID currently exists / has windows
            function hasWorkspace(wsId) {
                const list = Hyprland.workspaces.values
                for (let i = 0; i < list.length; i++) {
                    if (list[i].id === wsId) return true
                }
                return false
            }

            // Always show workspaces 1-5, plus any active or occupied workspace >= 6
            readonly property var visibleWorkspaces: {
                const ids = [1, 2, 3, 4, 5]
                const seen = { 1: true, 2: true, 3: true, 4: true, 5: true }
                const list = Hyprland.workspaces.values
                for (let i = 0; i < list.length; i++) {
                    const id = list[i].id
                    if (id > 0 && !seen[id]) {
                        seen[id] = true
                        ids.push(id)
                    }
                }
                const focusedId = Hyprland.focusedWorkspace?.id || 0
                if (focusedId > 0 && !seen[focusedId]) {
                    ids.push(focusedId)
                }
                ids.sort((a, b) => a - b)
                return ids
            }

            // Bottom hairline divider
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.border
            }

            // ── LEFT: Workspaces ────────────────────────────────────────────
            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: bar.visibleWorkspaces

                    Item {
                        id: wsItem
                        required property int modelData
                        readonly property int wsId: modelData
                        readonly property bool isActive: Hyprland.focusedWorkspace?.id === wsId
                        readonly property bool isOccupied: bar.hasWorkspace(wsId)

                        implicitWidth: Math.max(22, wsLabel.implicitWidth + 10)
                        implicitHeight: Theme.barHeight

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.max(19, wsLabel.implicitWidth + 8)
                            height: 19
                            radius: 4
                            color: wsItem.isActive
                                ? Theme.fgBright
                                : (wsMouse.containsMouse ? "#24ffffff" : "transparent")

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: wsLabel
                                anchors.centerIn: parent
                                text: wsItem.wsId.toString()
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: wsItem.isActive
                                color: wsItem.isActive
                                    ? Theme.bg
                                    : (wsMouse.containsMouse
                                        ? Theme.fgBright
                                        : (wsItem.isOccupied ? Theme.fg : Theme.muted))
                                opacity: (wsItem.isActive || wsItem.isOccupied || wsMouse.containsMouse) ? 1.0 : 0.65

                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.focusWorkspace(wsItem.wsId)
                        }
                    }
                }
            }

            // ── CENTER: Clock (left-click: calendar popout, right-click: date format)
            Text {
                anchors.centerIn: parent
                text: bar.showFullDate
                    ? Qt.formatDateTime(clock.date, "dd MMM yyyy")
                    : Qt.formatDateTime(clock.date, "dddd h:mm AP")
                color: (clockMouse.containsMouse || calendarPopup.isOpen) ? Theme.accent : Theme.fgBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: Font.Medium

                Behavior on color { ColorAnimation { duration: 120 } }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            bar.showFullDate = !bar.showFullDate
                        } else {
                            calendarPopup.toggle()
                        }
                    }
                }
            }

            // ── RIGHT: System Tray + Volume + System Monitor + Power Menu ───
            RowLayout {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                // System tray icons (left-click activate, right-click menu)
                RowLayout {
                    spacing: 10
                    visible: SystemTray.items.values.length > 0

                    Repeater {
                        model: SystemTray.items

                        Item {
                            id: trayItem
                            required property SystemTrayItem modelData
                            implicitWidth: 18
                            implicitHeight: 18

                            IconImage {
                                anchors.centerIn: parent
                                source: trayItem.modelData.icon
                                implicitSize: 16
                                mipmap: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (mouse) => {
                                    const pos = trayItem.mapToItem(null, mouse.x, bar.height)
                                    if (mouse.button === Qt.RightButton) {
                                        if (trayItem.modelData.hasMenu) {
                                            trayItem.modelData.display(bar, pos.x, pos.y)
                                        }
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        trayItem.modelData.secondaryActivate()
                                    } else {
                                        if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                                            trayItem.modelData.display(bar, pos.x, pos.y)
                                        } else {
                                            trayItem.modelData.activate()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Subtle divider between tray and controls
                Rectangle {
                    width: 1
                    height: 14
                    color: Theme.border
                    visible: SystemTray.items.values.length > 0
                }

                // Night Light toggle (hyprsunset — click or Super+N)
                Text {
                    text: ""
                    color: root.nightLightOn
                        ? "#fbbf24"
                        : (nlMouse.containsMouse ? Theme.fgBright : Theme.muted)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize

                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: nlMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleNightLight()
                    }
                }

                // Keyboard layout indicator (US / AR — click to switch, Alt+Shift synced live)
                Text {
                    text: root.kbLayout
                    color: langMouse.containsMouse ? Theme.fgBright : Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                    font.weight: Font.Medium

                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: langMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", root.mainKeyboard, "next"])
                    }
                }

                // Volume (left-click: Audio & Media popout, right-click: mute, scroll: +/-5%)
                Text {
                    text: root.volumeMuted
                        ? ""
                        : (root.volumePercent === 0 ? "" : (root.volumePercent < 50 ? "" : ""))
                    color: (volMouse.containsMouse || audioPopup.isOpen)
                        ? Theme.accent
                        : (root.volumeMuted ? Theme.muted : Theme.fg)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize

                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: volMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                                volRefreshDelay.restart()
                            } else {
                                audioPopup.toggle()
                            }
                        }
                        onWheel: (wheel) => {
                            const arg = wheel.angleDelta.y > 0 ? "5%+" : "5%-"
                            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", arg])
                            volRefreshDelay.restart()
                        }
                    }

                    Timer {
                        id: volRefreshDelay
                        interval: 90
                        onTriggered: {
                            root.refreshVolume()
                            volumeOsd.pollAndShow()
                        }
                    }
                }

                // System Monitor (left-click: live stats popout, right-click: btop)
                Text {
                    text: "󰍛"
                    color: (sysMouse.containsMouse || statsPopup.isOpen) ? Theme.accent : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize

                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: sysMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                statsPopup.openBtop()
                            } else {
                                statsPopup.toggle()
                            }
                        }
                    }
                }

                // Power Menu (native Quickshell overlay)
                Text {
                    text: "⏻"
                    color: (pwrMouse.containsMouse || powerMenu.isOpen) ? Theme.danger : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize

                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: pwrMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: powerMenu.toggle()
                    }
                }
            }
        }
    }
}
