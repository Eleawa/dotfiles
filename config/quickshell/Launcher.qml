// Custom Spotlight/Raycast-style App Launcher for Quickshell
// Toggle via: qs ipc call launcher toggle

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

Scope {
    id: launcherScope

    property bool isOpen: false
    property string query: ""
    property int selectedIndex: 0
    signal opened()

    // Safe arithmetic evaluator for "=expr" mode
    function evalMath(expr) {
        const cleaned = expr.replace(/\^/g, "**").trim()
        if (!cleaned || !/^[0-9+\-*/().%\s]+$/.test(cleaned)) return ""
        try {
            const val = Function(`"use strict"; return (${cleaned})`)()
            if (typeof val === "number" && Number.isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(parseFloat(val.toFixed(8)))
            }
        } catch (e) {}
        return ""
    }

    readonly property bool isMathMode: query.startsWith("=")
    readonly property bool isRunMode: query.startsWith(">")
    readonly property string mathResult: isMathMode ? evalMath(query.slice(1)) : ""

    // Ranked desktop application matches
    readonly property var filteredApps: {
        if (isMathMode || isRunMode) return []
        const raw = DesktopEntries.applications.values
        const q = query.trim().toLowerCase()
        const scored = []

        for (let i = 0; i < raw.length; i++) {
            const app = raw[i]
            if (!app || app.noDisplay || !app.name) continue

            const name = app.name.toLowerCase()
            const generic = (app.genericName || "").toLowerCase()
            const comment = (app.comment || "").toLowerCase()
            const kws = app.keywords ? app.keywords.join(" ").toLowerCase() : ""

            if (q === "") {
                scored.push({ app: app, score: 0 })
                continue
            }

            let score = -1
            if (name === q) score = 100
            else if (name.startsWith(q)) score = 80
            else if (name.includes(q)) score = 60
            else if (generic.includes(q)) score = 40
            else if (kws.includes(q)) score = 30
            else if (comment.includes(q)) score = 20
            else {
                // Subsequence fuzzy match on app name
                let qi = 0
                for (let ni = 0; ni < name.length && qi < q.length; ni++) {
                    if (name[ni] === q[qi]) qi++
                }
                if (qi === q.length) score = 10
            }

            if (score > 0) scored.push({ app: app, score: score })
        }

        scored.sort((a, b) => {
            if (b.score !== a.score) return b.score - a.score
            return a.app.name.localeCompare(b.app.name)
        })

        return scored.map(x => x.app)
    }

    function open() {
        query = ""
        selectedIndex = 0
        isOpen = true
        opened()
        focusTimer.restart()
    }

    function close() {
        isOpen = false
        query = ""
        selectedIndex = 0
    }

    function toggle() {
        if (isOpen) close()
        else open()
    }

    function launchApp(app) {
        if (!app) return
        close()
        const opts = {
            workingDirectory: app.workingDirectory || "",
            description: app.name || app.id || ""
        }
        if (app.runInTerminal && app.command && app.command.length > 0) {
            const cmd = ["ghostty", "-e"]
            for (let i = 0; i < app.command.length; i++) cmd.push(String(app.command[i]))
            Launch.run(cmd, opts)
        } else if (app.command && app.command.length > 0) {
            Launch.run(app.command, opts)
        } else {
            app.execute()
        }
    }

    function activateCurrent() {
        if (isMathMode) {
            if (mathResult !== "") {
                const res = mathResult
                close()
                Quickshell.execDetached(["sh", "-c", `printf '%s' "$1" | wl-copy && notify-send "Copied" "$1"`, "--", res])
            }
            return
        }
        if (isRunMode) {
            const cmd = query.slice(1).trim()
            if (cmd !== "") {
                close()
                Launch.run(["sh", "-c", cmd], { description: "Run: " + cmd })
            }
            return
        }
        if (filteredApps.length > 0) {
            const idx = Math.max(0, Math.min(selectedIndex, filteredApps.length - 1))
            launchApp(filteredApps[idx])
        }
    }

    function moveSelection(delta) {
        const count = filteredApps.length
        if (count === 0) return
        selectedIndex = (selectedIndex + delta + count) % count
        if (appList) appList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    onQueryChanged: {
        selectedIndex = 0
        if (appList) appList.positionViewAtBeginning()
    }

    // IPC entry point: `qs ipc call launcher toggle`
    IpcHandler {
        target: "launcher"

        function toggle(): void { launcherScope.toggle() }
        function open(): void   { launcherScope.open() }
        function close(): void  { launcherScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: searchInput.forceActiveFocus()
    }

    PanelWindow {
        id: overlay
        visible: launcherScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: launcherScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-launcher"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        // Dimmed backdrop — click anywhere outside card to close
        Rectangle {
            anchors.fill: parent
            color: "#73000000"

            MouseArea {
                anchors.fill: parent
                onClicked: launcherScope.close()
            }
        }

        // Centered launcher card
        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.22)
            width: 580
            height: 428
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"

            // Eat clicks inside the card so backdrop doesn't close it
            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                // ── SEARCH BAR ──────────────────────────────────────────────
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 12

                        Text {
                            text: launcherScope.isMathMode ? "󰃬" : (launcherScope.isRunMode ? "" : "")
                            color: launcherScope.query.length > 0 ? Theme.fgBright : Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search apps, =math, >run…"
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                visible: searchInput.text.length === 0
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.fgBright
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                clip: true
                                text: launcherScope.query
                                onTextChanged: launcherScope.query = text

                                Keys.onEscapePressed: launcherScope.close()
                                Keys.onReturnPressed: launcherScope.activateCurrent()
                                Keys.onEnterPressed: launcherScope.activateCurrent()
                                Keys.onDownPressed: launcherScope.moveSelection(1)
                                Keys.onUpPressed: launcherScope.moveSelection(-1)
                                Keys.onTabPressed: launcherScope.moveSelection(1)
                                Keys.onBacktabPressed: launcherScope.moveSelection(-1)
                                Keys.onPressed: (event) => {
                                    if (event.modifiers & Qt.ControlModifier) {
                                        if (event.key === Qt.Key_N || event.key === Qt.Key_J) {
                                            launcherScope.moveSelection(1)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_P || event.key === Qt.Key_K) {
                                            launcherScope.moveSelection(-1)
                                            event.accepted = true
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            text: launcherScope.isMathMode
                                ? "MATH"
                                : (launcherScope.isRunMode ? "CMD" : launcherScope.filteredApps.length.toString())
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

                // ── RESULTS BODY ────────────────────────────────────────────
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // Calculator result view (=expr)
                    Item {
                        anchors.fill: parent
                        visible: launcherScope.isMathMode

                        Column {
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: launcherScope.mathResult !== "" ? launcherScope.mathResult : "Type an expression…"
                                color: launcherScope.mathResult !== "" ? Theme.fgBright : Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: launcherScope.mathResult !== "" ? 32 : 14
                                font.bold: launcherScope.mathResult !== ""
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: launcherScope.mathResult !== ""
                                text: "Press Enter to copy result"
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }

                    // Run command view (>cmd)
                    Item {
                        anchors.fill: parent
                        visible: launcherScope.isRunMode

                        Column {
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: launcherScope.query.slice(1).trim() || "Type a shell command…"
                                color: launcherScope.query.slice(1).trim() ? Theme.fgBright : Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: launcherScope.query.slice(1).trim().length > 0
                                text: "Press Enter to execute"
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }

                    // Empty search state
                    Text {
                        anchors.centerIn: parent
                        visible: !launcherScope.isMathMode && !launcherScope.isRunMode && launcherScope.filteredApps.length === 0
                        text: "No matching applications"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }

                    // Desktop applications list
                    ListView {
                        id: appList
                        anchors.fill: parent
                        anchors.topMargin: 6
                        anchors.bottomMargin: 6
                        visible: !launcherScope.isMathMode && !launcherScope.isRunMode
                        model: launcherScope.filteredApps
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            id: rowItem
                            required property var modelData
                            required property int index

                            readonly property bool isSelected: index === launcherScope.selectedIndex

                            width: appList.width
                            height: 46

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                color: rowItem.isSelected
                                    ? "#242424"
                                    : (rowMouse.containsMouse ? "#1d1d1d" : "transparent")

                                // Crisp left selection indicator bar
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: 3
                                    color: Theme.fgBright
                                    visible: rowItem.isSelected
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 12

                                    // App icon with clean glyph fallback
                                    Item {
                                        Layout.preferredWidth: 26
                                        Layout.preferredHeight: 26

                                        IconImage {
                                            id: appIcon
                                            anchors.centerIn: parent
                                            source: rowItem.modelData.icon
                                                ? Quickshell.iconPath(rowItem.modelData.icon, true)
                                                : ""
                                            implicitSize: 24
                                            mipmap: true
                                            visible: status === Image.Ready
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰀻"
                                            color: Theme.muted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 18
                                            visible: appIcon.status !== Image.Ready
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: rowItem.modelData.name || ""
                                            color: rowItem.isSelected ? Theme.fgBright : Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.bold: rowItem.isSelected
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: rowItem.modelData.genericName || rowItem.modelData.comment || ""
                                            visible: text.length > 0
                                            color: Theme.muted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Text {
                                        visible: rowItem.isSelected
                                        text: "↵"
                                        color: Theme.muted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: launcherScope.selectedIndex = rowItem.index
                                    onClicked: launcherScope.launchApp(rowItem.modelData)
                                }
                            }
                        }
                    }
                }

                // ── FOOTER HINTS ────────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    color: "#111111"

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
                        spacing: 16

                        Text {
                            text: "↵ Open    ↑↓ Navigate    = Math    > Run"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "Esc Close"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
}
