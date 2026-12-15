import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../theme"

// Small top OSD for volume/brightness (no exclusive zone, no window layout impact).
PanelWindow {
    id: osd
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 56
    exclusiveZone: 0
    color: "transparent"
    mask: Region {} // click-through
    visible: shown

    property bool shown: false
    property string kind: "volume" // volume | brightness
    property int value: 0
    property bool muted: false

    function refresh(k) {
        kind = k
        if (k === "volume") volProc.running = true
        else briProc.running = true
    }

    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo 'Volume: 0.00'"]
        stdout: StdioCollector {
            id: volOut
            onStreamFinished: {
                var t = volOut.text.trim()
                var m = t.match(/([0-9]+\.?[0-9]*)/)
                osd.value = m ? Math.round(parseFloat(m[1]) * 100) : 0
                osd.muted = t.indexOf("MUTED") !== -1
            }
        }
    }

    Process {
        id: briProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{print $4}' | tr -d '%' || echo 0"]
        stdout: StdioCollector {
            id: briOut
            onStreamFinished: {
                var n = parseInt(briOut.text.trim().replace('%',''))
                osd.value = isNaN(n) ? 0 : n
                osd.muted = false
            }
        }
    }

    Rectangle {
        id: pill
        width: 230
        height: 36
        radius: 10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 10
        color: Theme.bg
        border.color: Theme.border
        border.width: 1
        opacity: osd.shown ? 0.96 : 0
        scale: osd.shown ? 1 : 0.96

        Behavior on opacity { NumberAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 120 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
                text: osd.kind === "volume" ? (osd.muted ? "󰝟" : "󰕾") : "󰃠"
                color: osd.muted ? Theme.muted : Theme.accent
                font.family: Theme.fontMono
                font.pixelSize: 14
            }

            Rectangle {
                Layout.fillWidth: true
                height: 5
                radius: 3
                color: Theme.surfaceAlt

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, osd.value / 100))
                    height: parent.height
                    radius: 3
                    color: osd.muted ? Theme.muted : Theme.accent
                    Behavior on width { NumberAnimation { duration: 80 } }
                }
            }

            Text {
                text: osd.value + "%"
                color: Theme.muted
                font.family: Theme.fontMono
                font.pixelSize: 10
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
