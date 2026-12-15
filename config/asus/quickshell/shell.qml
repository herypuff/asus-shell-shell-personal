import Quickshell
import Quickshell.Io
import QtQuick
import "modules"
import "theme"

// asus shell: bar + launcher + OSD + wallpaper picker.
// IPC: launcher toggle/open/close, osd showVolume/showBrightness/hide, wallpaper pick
ShellRoot {
    id: root
    property bool launcherOpen: false
    property bool wallpaperPickerActive: false
    property bool osdVisible: false
    property string osdKind: "volume" // volume | brightness
    property int osdValue: 0
    property bool osdMuted: false

    function showOsd(kind) {
        osdKind = kind
        osd.refresh(kind)
        osdVisible = true
        osdHideTimer.restart()
    }

    Bar {
        id: bar
        onLauncherRequested: root.launcherOpen = !root.launcherOpen
        onWallpaperRequested: root.wallpaperPickerActive = !root.wallpaperPickerActive
    }

    // Lazy-load overlays to reduce idle CPU/RAM.
    Loader {
        active: root.launcherOpen
        asynchronous: true
        sourceComponent: Component { Launcher { visible: true; onDismissed: root.launcherOpen = false } }
    }
    Loader {
        active: root.wallpaperPickerActive
        asynchronous: true
        sourceComponent: Component {
            WallpaperPicker {
                shown: true
                onDismissed: root.wallpaperPickerActive = false
            }
        }
    }

    Osd { id: osd; shown: root.osdVisible; kind: root.osdKind; value: root.osdValue; muted: root.osdMuted }
    Timer { id: osdHideTimer; interval: 1600; onTriggered: root.osdVisible = false }

    // Keep the bar theme in sync with the wallpaper that is actually being
    // displayed, even if it was changed by another tool or app.
    property string _lastWallpaperPath: ""

    Process {
        id: wallpaperQuery
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = this.text.match(/currently displaying: image: (.+)$/m)
                if (m)
                    root._syncWallpaper(m[1].trim())
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wallpaperQuery.running) wallpaperQuery.running = true
    }

    Process {
        id: themeApply
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0)
                root._lastWallpaperPath = ""
        }
    }

    function _syncWallpaper(path) {
        if (!path || path === _lastWallpaperPath)
            return
        _lastWallpaperPath = path
        themeApply.command = ["/home/hery/.config/asus/scripts/wallpaper/sync_wallpaper.sh", path]
        themeApply.running = true
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.launcherOpen = !root.launcherOpen }
        function open() { root.launcherOpen = true }
        function close() { root.launcherOpen = false }
    }
    IpcHandler {
        target: "osd"
        function showVolume() { root.showOsd("volume") }
        function showBrightness() { root.showOsd("brightness") }
        function hide() { root.osdVisible = false }
    }
    IpcHandler {
        target: "wallpaper"
        function pick() { root.wallpaperPickerActive = !root.wallpaperPickerActive }
    }
}
