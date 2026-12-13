// Minimal Monthly Calendar Popout (triggered by clicking Clock on bar)

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: calScope

    property bool isOpen: false
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0-11
    signal opened()

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var weekdays: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    function resetToToday() {
        const now = new Date()
        viewYear = now.getFullYear()
        viewMonth = now.getMonth()
    }

    function shiftMonth(delta) {
        let m = viewMonth + delta
        let y = viewYear
        while (m < 0) { m += 12; y -= 1 }
        while (m > 11) { m -= 12; y += 1 }
        viewMonth = m
        viewYear = y
    }

    function open() {
        resetToToday()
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

    // Build 42-cell (6 weeks) Monday-first grid
    readonly property var dayCells: {
        const now = new Date()
        const todayY = now.getFullYear()
        const todayM = now.getMonth()
        const todayD = now.getDate()

        const first = new Date(viewYear, viewMonth, 1)
        const startOffset = (first.getDay() + 6) % 7 // Monday = 0
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate()
        const daysInPrev = new Date(viewYear, viewMonth, 0).getDate()

        const cells = []
        for (let i = 0; i < 42; i++) {
            let dayNum
            let inMonth = true
            let isToday = false
            if (i < startOffset) {
                dayNum = daysInPrev - startOffset + i + 1
                inMonth = false
            } else if (i >= startOffset + daysInMonth) {
                dayNum = i - (startOffset + daysInMonth) + 1
                inMonth = false
            } else {
                dayNum = i - startOffset + 1
                isToday = (viewYear === todayY && viewMonth === todayM && dayNum === todayD)
            }
            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday })
        }
        return cells
    }

    IpcHandler {
        target: "calendar"
        function toggle(): void { calScope.toggle() }
        function open(): void   { calScope.open() }
        function close(): void  { calScope.close() }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: calCard.forceActiveFocus()
    }

    PanelWindow {
        visible: calScope.isOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: calScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-calendar"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        // Transparent click-outside catcher
        MouseArea {
            anchors.fill: parent
            onClicked: calScope.close()
        }

        Rectangle {
            id: calCard
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.barHeight + 8
            width: 280
            height: 274
            color: Theme.bg
            border.width: 1
            border.color: "#99e4e4e7"
            focus: calScope.isOpen

            Keys.onEscapePressed: calScope.close()
            Keys.onLeftPressed: calScope.shiftMonth(-1)
            Keys.onRightPressed: calScope.shiftMonth(1)

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                // Month & Year navigation header
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    color: "#111111"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12

                        Text {
                            text: "‹"
                            color: prevMouse.containsMouse ? Theme.fgBright : Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 16

                            MouseArea {
                                id: prevMouse
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calScope.shiftMonth(-1)
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: `${calScope.monthNames[calScope.viewMonth]} ${calScope.viewYear}`
                            color: titleMouse.containsMouse ? Theme.fgBright : Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true

                            MouseArea {
                                id: titleMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calScope.resetToToday()
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "›"
                            color: nextMouse.containsMouse ? Theme.fgBright : Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 16

                            MouseArea {
                                id: nextMouse
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calScope.shiftMonth(1)
                            }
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

                // Weekday headers + 6-week day grid
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 12
                    spacing: 6

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 7
                        columnSpacing: 4

                        Repeater {
                            model: calScope.weekdays

                            Text {
                                required property string modelData
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 7
                        rowSpacing: 4
                        columnSpacing: 4

                        Repeater {
                            model: calScope.dayCells

                            Item {
                                id: dayCell
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 24
                                    radius: 4
                                    color: dayCell.modelData.isToday ? Theme.fgBright : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: dayCell.modelData.day.toString()
                                        color: dayCell.modelData.isToday
                                            ? Theme.bg
                                            : (dayCell.modelData.inMonth ? Theme.fg : "#444444")
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.bold: dayCell.modelData.isToday
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
