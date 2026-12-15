pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// asus reactive theme: colors come from shared/palette.json (generated from
// the wallpaper) and refresh automatically when that file changes.
QtObject {
    id: theme

    property var _palette: ({
        bg: "#0C0C0C",
        surface: "#151616",
        surface_alt: "#121213",
        fg: "#E6E6E6",
        muted: "#9A9A9A",
        accent: "#7AA2F7",
        accent2: "#BB9AF7",
        border: "#28292A",
        danger: "#E07A7A",
        success: "#A8D5A2"
    })

    function _applyPalette(text) {
        try {
            const doc = JSON.parse(text)
            if (doc && doc.colors)
                theme._palette = doc.colors
        } catch (e) {
            console.warn("asus theme: invalid palette.json:", e)
        }
    }

    // Read the generated palette from disk. Polling is used instead of a file
    // watcher because watchers proved unreliable for in-place rewrites. Reading
    // a tiny JSON file every couple of seconds is cheap.
    property Process paletteReader: Process {
        command: ["cat", "/home/hery/.config/asus/shared/palette.json"]
        stdout: StdioCollector {
            onStreamFinished: theme._applyPalette(this.text)
        }
    }

    property Timer palettePoll: Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!theme.paletteReader.running)
                theme.paletteReader.running = true
        }
    }

    readonly property color bg: _palette.bg ?? "#0C0C0C"
    readonly property color surface: _palette.surface ?? "#151616"
    readonly property color surfaceAlt: _palette.surface_alt ?? "#121213"
    readonly property color fg: _palette.fg ?? "#E6E6E6"
    readonly property color muted: _palette.muted ?? "#9A9A9A"
    readonly property color accent: _palette.accent ?? "#7AA2F7"
    readonly property color accent2: _palette.accent2 ?? "#BB9AF7"
    readonly property color border: _palette.border ?? "#28292A"
    readonly property color danger: _palette.danger ?? "#E07A7A"
    readonly property color success: _palette.success ?? "#A8D5A2"

    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontSans: "Inter"

    readonly property int radius: 10
    readonly property int gap: 8
    readonly property int barHeight: 34
}
