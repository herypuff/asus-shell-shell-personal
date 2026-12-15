import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../theme"

// Minimal launcher overlay: filter a few commands/apps and run via shell.
PanelWindow {
    id: launcher
    anchors.top: true
    anchors.left: true
    anchors.right: true
    anchors.bottom: true
    color: "transparent"
    visible: false

    signal dismissed()

    property string query: ""
    property var items: [
        { name: "Terminal (kitty)", cmd: "kitty" },
        { name: "File Manager (thunar)", cmd: "thunar" },
        { name: "Browser (firefox)", cmd: "firefox" },
        { name: "Toggle Gaming Mode", cmd: "sh -c ~/.config/asus/hypr/modes/toggle-gaming.sh" },
        { name: "Reload Quickshell", cmd: "true" }
    ]

    function filtered() {
        var q = query.toLowerCase().trim()
        if (q === "") return items
        return items.filter(function(it) { return it.name.toLowerCase().indexOf(q) !== -1 || it.cmd.toLowerCase().indexOf(q) !== -1 })
    }

    function runItem(item) {
        if (!item) return
        runner.command = ["sh", "-c", item.cmd]
        runner.running = true
        query = ""
        launcher.dismissed()
    }

    Process { id: runner }

    // Click outside to dismiss.
    MouseArea { anchors.fill: parent; onClicked: launcher.dismissed() }

    Rectangle {
        width: 520
        height: 320
        radius: Theme.radius
        color: Theme.bg
        border.color: Theme.border
        border.width: 1
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 120

        // Stop click-through.
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text { text: "Launcher"; color: Theme.fg; font.family: Theme.fontSans; font.pixelSize: 16; font.bold: true }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 36
                radius: 8; color: Theme.surface; border.color: Theme.border
                TextInput {
                    id: input
                    anchors.fill: parent; anchors.margins: 10
                    color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.bg
                    font.family: Theme.fontMono; font.pixelSize: 13
                    text: launcher.query
                    onTextChanged: launcher.query = text
                    focus: launcher.visible
                    Keys.onEscapePressed: launcher.dismissed()
                    Keys.onReturnPressed: launcher.runItem(launcher.filtered()[0])
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter
                    text: "Type to filter... (Enter to run, Esc to close)"
                    color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 11
                    visible: input.text.length === 0
                }
            }

            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 6
                model: launcher.filtered()
                delegate: Rectangle {
                    width: ListView.view.width; height: 38; radius: 7
                    color: ma.containsMouse ? Theme.surfaceAlt : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        Text { text: modelData.name; color: Theme.fg; font.family: Theme.fontSans; font.pixelSize: 13; Layout.fillWidth: true }
                        Text { text: modelData.cmd; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.preferredWidth: 180 }
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: launcher.runItem(modelData) }
                }
            }
        }
    }

    onVisibleChanged: if (visible) { query = ""; input.forceActiveFocus() }
}
