import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../theme"

// Top bar: workspace dots + focused window | clock | battery + wallpaper
PanelWindow {
    id: bar
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theme.barHeight
    color: Theme.bg
    exclusiveZone: implicitHeight

    signal launcherRequested()   // compat (unused)
    signal wallpaperRequested()

    property string clockText: "--:--"
    property int activeWs: 1
    property var workspaces: [1]
    property string focusedWindow: "Desktop"
    property int batteryPct: -1
    property string batteryStatus: "Unknown"
    property bool hasBattery: false

    Process { id: clockProc; command: ["date", "+%H:%M"]; stdout: StdioCollector { id: clockOut; onStreamFinished: bar.clockText = clockOut.text.trim() } }

    // Active workspace + focused title (fast, lightweight).
    Process {
        id: stateProc
        command: ["sh", "-c", "hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1'; echo '---'; hyprctl activewindow -j 2>/dev/null | jq -r '.title // empty' 2>/dev/null"]
        stdout: StdioCollector {
            id: stateOut
            onStreamFinished: {
                var parts = stateOut.text.split("---")
                if (parts.length < 1) return
                var n = parseInt((parts[0] || "").trim())
                if (!isNaN(n) && n > 0) bar.activeWs = n
                var title = parts.length > 1 ? parts.slice(1).join("---").trim() : ""
                bar.focusedWindow = title !== "" ? title : "Desktop"
                // Ensure active workspace dot exists.
                var maxId = bar.activeWs
                for (var i = 0; i < bar.workspaces.length; i++) if (bar.workspaces[i] > maxId) maxId = bar.workspaces[i]
                if (maxId !== bar.workspaces.length || bar.workspaces.indexOf(bar.activeWs) === -1) {
                    var full = []; for (var j = 1; j <= maxId; j++) full.push(j); bar.workspaces = full
                }
            }
        }
    }

    // Workspace list (slow; changes rarely).
    Process {
        id: wsListProc
        command: ["sh", "-c", "hyprctl workspaces -j 2>/dev/null | jq -r '.[].id' 2>/dev/null | awk '$1>0' | sort -n | tr '\\n' ' '"]
        stdout: StdioCollector {
            id: wsListOut
            onStreamFinished: {
                var parts = wsListOut.text.trim().split(/\s+/).filter(function(x){ return x !== "" })
                var ids = parts.map(function(x){ return parseInt(x) }).filter(function(x){ return !isNaN(x) && x > 0 })
                var maxId = bar.activeWs
                for (var i = 0; i < ids.length; i++) if (ids[i] > maxId) maxId = ids[i]
                if (maxId < 1) maxId = 1
                var full = []; for (var j = 1; j <= maxId; j++) full.push(j)
                bar.workspaces = full
            }
        }
    }

    // Battery (slow poll).
    Process {
        id: batProc
        command: ["sh", "-c", "bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); if [ -n \"$bat\" ]; then cat \"$bat/capacity\" 2>/dev/null; cat \"$bat/status\" 2>/dev/null; else echo NA; fi"]
        stdout: StdioCollector {
            id: batOut
            onStreamFinished: {
                var lines = batOut.text.trim().split(/\n+/)
                if (!lines.length || lines[0] === "NA" || lines[0] === "") { bar.hasBattery = false; return }
                bar.hasBattery = true
                bar.batteryPct = parseInt(lines[0]) || 0
                bar.batteryStatus = (lines[1] || "Unknown").trim()
            }
        }
    }

    // Polling: responsive but light.
    Timer { interval: 100; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!stateProc.running) stateProc.running = true }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!wsListProc.running) wsListProc.running = true }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!clockProc.running) clockProc.running = true }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!batProc.running) batProc.running = true }

    Rectangle {
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.border
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            // Left: workspace dots + focused window
            RowLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: 10

                Row {
                    spacing: 6
                    Layout.alignment: Qt.AlignVCenter
                    Repeater {
                        model: bar.workspaces
                        delegate: Item {
                            width: 10; height: 10
                            readonly property bool active: Number(modelData) === Number(bar.activeWs)
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.active ? 9 : 6
                                height: width
                                radius: width / 2
                                color: parent.active ? Theme.accent : "transparent"
                                border.color: parent.active ? Theme.accent : Theme.muted
                                border.width: 1
                                opacity: parent.active ? 1 : 0.65
                                Behavior on width { NumberAnimation { duration: 120 } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }
                        }
                    }
                }

                Text {
                    text: bar.focusedWindow
                    color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 11
                    elide: Text.ElideRight; Layout.fillWidth: true; verticalAlignment: Text.AlignVCenter
                }
            }

            // Center: clock
            Text {
                text: bar.clockText
                color: Theme.fg; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            // Right: wallpaper button + battery
            RowLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                spacing: 10; layoutDirection: Qt.RightToLeft

                Row {
                    spacing: 6; LayoutMirroring.enabled: false
                    visible: bar.hasBattery
                    Text {
                        text: {
                            if (!bar.hasBattery) return ""
                            if (bar.batteryStatus === "Charging") return "󰂄"
                            var p = bar.batteryPct
                            if (p >= 90) return "󰁹"
                            if (p >= 60) return "󰂀"
                            if (p >= 40) return "󰁾"
                            if (p >= 20) return "󰁼"
                            return "󰁺"
                        }
                        color: (bar.batteryPct <= 20 && bar.batteryStatus !== "Charging") ? Theme.danger : Theme.accent2
                        font.family: Theme.fontMono; font.pixelSize: 13
                    }
                    Text { text: bar.hasBattery ? (bar.batteryPct + "%") : ""; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 11 }
                }

                Rectangle {
                    width: 24; height: 24; radius: 6
                    color: wma.containsMouse ? Theme.surfaceAlt : Theme.surface
                    border.color: Theme.border
                    LayoutMirroring.enabled: false
                    Text { anchors.centerIn: parent; text: "󰸉"; color: Theme.accent2; font.family: Theme.fontMono; font.pixelSize: 13 }
                    MouseArea { id: wma; anchors.fill: parent; hoverEnabled: true; onClicked: bar.wallpaperRequested() }
                }
            }
        }
    }
}
