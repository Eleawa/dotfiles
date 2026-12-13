// Native Quickshell Clipboard History Overlay
// Toggle via: qs ipc call clipboard toggle  (Super + Shift + V)

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: clipScope

    property bool isOpen: false
    property string query: ""
    property int selectedIndex: 0
    property var historyItems: []
    signal opened()

    readonly property var filteredItems: {
        const q = query.trim().toLowerCase()
        if (q === "") return historyItems
        return historyItems.filter(item => item.toLowerCase().includes(q))
    }

    function previewText(str) {
        return str.replace(/\r?\n/g, " ↵ ").replace(/\t/g, "  ").trim()
    }

    function loadHistory() {
        readProc.running = false
        readProc.running = true
    }

    function open() {
        query = ""
        selectedIndex = 0
        isOpen = true
        opened()
        loadHistory()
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

    function copyItem(text) {
        if (text === undefined || text === null) return
        close()
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "--", text])
    }

    function deleteSelected() {
        if (filteredItems.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, filteredItems.length - 1))
        const target = filteredItems[idx]
        const next = historyItems.filter(x => x !== target)
        historyItems = next
        saveHistory(next)
        if (selectedIndex >= filteredItems.length) {
            selectedIndex = Math.max(0, filteredItems.length - 1)
        }
    }

    function clearAll() {
        historyItems = []
        selectedIndex = 0
        saveHistory([])
    }

    function saveHistory(arr) {
        const payload = JSON.stringify(arr)
        Quickshell.execDetached([
            "sh", "-c",
            'mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-clip" && printf "%s" "$1" > "${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-clip/history.json"',
            "--", payload
        ])
    }

    function moveSelection(delta) {
        const count = filteredItems.length
        if (count === 0) return
        selectedIndex = (selectedIndex + delta + count) % count
        if (clipList) clipList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    onQueryChanged: {
        selectedIndex = 0
        if (clipList) clipList.positionViewAtBeginning()
    }

    Process {
        id: readProc
        command: ["sh", "-c", 'cat "${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-clip/history.json" 2>/dev/null || echo "[]"']
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text.trim() || "[]")
                    if (Array.isArray(parsed)) clipScope.historyItems = parsed
                } catch (e) {
                    clipScope.historyItems = []
                }
            }
        }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { clipScope.toggle() }
        function open(): void   { clipScope.open() }
        function close(): void  { clipScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: clipSearch.forceActiveFocus()
    }

    PanelWindow {
        visible: clipScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: clipScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-clipboard"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: "#73000000"

            MouseArea {
                anchors.fill: parent
                onClicked: clipScope.close()
            }
        }

        Rectangle {
            id: clipCard
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.22)
            width: 580
            height: 428
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                // Search bar
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 12

                        Text {
                            text: "󰅌"
                            color: clipScope.query.length > 0 ? Theme.fgBright : Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search clipboard history…"
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                visible: clipSearch.text.length === 0
                            }

                            TextInput {
                                id: clipSearch
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.fgBright
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                clip: true
                                text: clipScope.query
                                onTextChanged: clipScope.query = text

                                Keys.onEscapePressed: clipScope.close()
                                Keys.onReturnPressed: {
                                    if (clipScope.filteredItems.length > 0) {
                                        clipScope.copyItem(clipScope.filteredItems[clipScope.selectedIndex])
                                    }
                                }
                                Keys.onEnterPressed: {
                                    if (clipScope.filteredItems.length > 0) {
                                        clipScope.copyItem(clipScope.filteredItems[clipScope.selectedIndex])
                                    }
                                }
                                Keys.onDownPressed: clipScope.moveSelection(1)
                                Keys.onUpPressed: clipScope.moveSelection(-1)
                                Keys.onTabPressed: clipScope.moveSelection(1)
                                Keys.onBacktabPressed: clipScope.moveSelection(-1)
                                Keys.onDeletePressed: clipScope.deleteSelected()
                                Keys.onPressed: (event) => {
                                    if (event.modifiers & Qt.ControlModifier) {
                                        if (event.key === Qt.Key_N || event.key === Qt.Key_J) {
                                            clipScope.moveSelection(1); event.accepted = true
                                        } else if (event.key === Qt.Key_P || event.key === Qt.Key_K) {
                                            clipScope.moveSelection(-1); event.accepted = true
                                        } else if (event.key === Qt.Key_D) {
                                            clipScope.deleteSelected(); event.accepted = true
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            text: clipScope.filteredItems.length.toString()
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

                // Entries list
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        visible: clipScope.filteredItems.length === 0
                        text: clipScope.historyItems.length === 0
                            ? "Clipboard history is empty — copy some text!"
                            : "No matching clipboard entries"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }

                    ListView {
                        id: clipList
                        anchors.fill: parent
                        anchors.topMargin: 6
                        anchors.bottomMargin: 6
                        model: clipScope.filteredItems
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            id: clipRow
                            required property string modelData
                            required property int index

                            readonly property bool isSelected: index === clipScope.selectedIndex

                            width: clipList.width
                            height: 46

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                color: clipRow.isSelected
                                    ? "#242424"
                                    : (clipRowMouse.containsMouse ? "#1d1d1d" : "transparent")

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: 3
                                    color: Theme.fgBright
                                    visible: clipRow.isSelected
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    Text {
                                        text: `${clipRow.index + 1}`
                                        color: Theme.muted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        Layout.preferredWidth: 20
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: clipScope.previewText(clipRow.modelData)
                                        color: clipRow.isSelected ? Theme.fgBright : Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }

                                    Text {
                                        visible: clipRow.isSelected
                                        text: "↵"
                                        color: Theme.muted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                    }
                                }

                                MouseArea {
                                    id: clipRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: clipScope.selectedIndex = clipRow.index
                                    onClicked: clipScope.copyItem(clipRow.modelData)
                                }
                            }
                        }
                    }
                }

                // Footer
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
                        spacing: 14

                        Text {
                            text: "↵ Copy    Del Remove    Esc Close"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: clipScope.historyItems.length > 0
                            text: "Clear all"
                            color: clearMouse.containsMouse ? Theme.danger : Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11

                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: clipScope.clearAll()
                            }
                        }
                    }
                }
            }
        }
    }
}
