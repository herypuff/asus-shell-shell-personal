import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel

// Wallpaper picker overlay: transparent background, wallpapers only.
PanelWindow {
    id: root
    anchors.top: true; anchors.left: true; anchors.right: true; anchors.bottom: true
    visible: shown
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "asus:wallpaper-picker"

    property bool shown: false
    property string wallsDir: "/home/hery/Imágenes/wallpaper"
    property bool closeOnExit: false
    signal dismissed()

    function open() { shown = true }
    function close() { shown = false; dismissed() }
    function toggle() { shown ? close() : open() }

    function apply(fileUrl) {
        var path = decodeURIComponent(String(fileUrl).replace("file://", ""))
        applyProc.command = ["/home/hery/.config/asus/scripts/wallpaper/set_wallpaper.sh", path]
        // Detach so the script keeps running even after this overlay closes
        // (closing destroys the picker component and its Process).
        if (applyProc.startDetached()) {
            close()
        } else {
            // Fallback: keep the overlay alive until the process finishes.
            root.closeOnExit = true
            applyProc.running = true
        }
    }

    Process {
        id: applyProc
        onExited: if (root.closeOnExit) root.close()
    }

    FolderListModel {
        id: wallModel
        folder: "file://" + root.wallsDir
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // Transparent click-away area.
    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Item {
        anchors.fill: parent
        focus: root.shown
        Keys.onEscapePressed: root.close()
        Keys.onLeftPressed: carousel.decrementCurrentIndex()
        Keys.onRightPressed: carousel.incrementCurrentIndex()
        Keys.onReturnPressed: carousel.applyCurrent()
        Keys.onEnterPressed: carousel.applyCurrent()

        ListView {
            id: carousel
            anchors.left: parent.left; anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 420
            orientation: ListView.Horizontal
            model: wallModel
            spacing: 0; clip: false
            cacheBuffer: 2000
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: (width - 360) / 2
            preferredHighlightEnd: (width + 360) / 2
            highlightMoveDuration: 260
            snapMode: ListView.SnapToItem
            boundsBehavior: Flickable.StopAtBounds

            function applyCurrent() {
                if (currentIndex < 0 || currentIndex >= wallModel.count) return
                root.apply(wallModel.get(currentIndex, "fileUrl"))
            }

            delegate: Item {
                id: slot
                width: 360; height: carousel.height
                readonly property real d: (x + width / 2 - (carousel.contentX + carousel.width / 2)) / width
                readonly property real ad: Math.abs(d)
                readonly property real sc: ad <= 1 ? (0.72 + (1 - ad) * 0.28) : 0.72 * Math.pow(0.9, ad - 1)
                z: Math.round(100 - ad * 10)
                opacity: Math.max(0.25, Math.min(1, 1.1 - 0.3 * ad))

                Item {
                    id: card
                    anchors.centerIn: parent
                    width: 520; height: 300
                    scale: slot.sc
                    transformOrigin: Item.Center
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.18 * Math.max(-1, Math.min(1, slot.d)), 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }

                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        source: model.fileUrl
                        asynchronous: true; cache: true; smooth: true
                        sourceSize: Qt.size(640, 360)
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: slot.ad < 0.5 ? carousel.applyCurrent() : (carousel.currentIndex = index)
                    }
                }
            }
        }
    }
}
