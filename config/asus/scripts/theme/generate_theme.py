#!/usr/bin/env python3
"""Generate asus theme files from a wallpaper image.

Outputs (inside a config root):
- shared/palette.json
- quickshell/theme/Theme.qml
- hypr/colors.conf
- kitty/colors.conf
"""
from __future__ import annotations

import argparse
import colorsys
import json
import shutil
import subprocess
from pathlib import Path

DEFAULT_PALETTE = {
    "name": "asus-default",
    "wallpaper": None,
    "colors": {
        "bg": "#0D0D0D",
        "surface": "#1A1A1A",
        "surface_alt": "#141414",
        "fg": "#E0E0E0",
        "muted": "#888888",
        "accent": "#8AB4F8",
        "accent2": "#A8D5A2",
        "border": "#2A2A2A",
        "danger": "#E07A7A",
        "success": "#A8D5A2",
    },
}


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return max(lo, min(hi, v))


def rgb_to_hex(rgb: tuple[int, int, int]) -> str:
    return "#{:02X}{:02X}{:02X}".format(*rgb)


def hex_to_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def mix(a: str, b: str, t: float) -> str:
    ar, ag, ab = hex_to_rgb(a)
    br, bg, bb = hex_to_rgb(b)
    return rgb_to_hex((round(ar + (br - ar) * t), round(ag + (bg - ag) * t), round(ab + (bb - ab) * t)))


def adjust(hex_color: str, *, sat: float = 1.0, light: float = 1.0) -> str:
    r, g, b = [c / 255.0 for c in hex_to_rgb(hex_color)]
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    s = clamp(s * sat)
    l = clamp(l * light)
    r2, g2, b2 = colorsys.hls_to_rgb(h, l, s)
    return rgb_to_hex((round(r2 * 255), round(g2 * 255), round(b2 * 255)))


def luminance(hex_color: str) -> float:
    r, g, b = [c / 255.0 for c in hex_to_rgb(hex_color)]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ensure_readable(hex_color: str, min_light: float = 0.45) -> str:
    """Raise HLS lightness of very dark accents so they stay visible on the
    dark UI while keeping the wallpaper's hue. Never invent saturation."""
    r, g, b = [c / 255.0 for c in hex_to_rgb(hex_color)]
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    if l >= min_light:
        return hex_color
    r2, g2, b2 = colorsys.hls_to_rgb(h, min_light, s)
    return rgb_to_hex((round(r2 * 255), round(g2 * 255), round(b2 * 255)))


def _extract_colors_pillow(image_path: Path) -> list[str]:
    from PIL import Image  # type: ignore
    img = Image.open(image_path).convert("RGB").resize((96, 96))
    paletted = img.convert("P", palette=Image.Palette.ADAPTIVE, colors=8)
    palette = paletted.getpalette()[: 8 * 3]
    color_counts = paletted.getcolors() or []
    entries = []
    for count, idx in color_counts:
        base = idx * 3
        rgb = tuple(palette[base:base + 3])
        entries.append((count, rgb_to_hex(rgb)))
    entries.sort(reverse=True, key=lambda x: x[0])
    return [c for _, c in entries]


def _extract_colors_ffmpeg(image_path: Path) -> list[str]:
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return []
    cmd = [ffmpeg, "-v", "error", "-i", str(image_path), "-vf", "scale=16:16,format=rgb24", "-f", "rawvideo", "-frames:v", "1", "-"]
    proc = subprocess.run(cmd, capture_output=True)
    data = proc.stdout
    if proc.returncode != 0 or len(data) < 3:
        return []
    pixels = [tuple(data[i:i + 3]) for i in range(0, len(data) - 2, 3)]
    buckets: dict[tuple[int, int, int], int] = {}
    for r, g, b in pixels:
        key = (r // 32, g // 32, b // 32)
        buckets[key] = buckets.get(key, 0) + 1
    ranked = sorted(buckets.items(), key=lambda kv: kv[1], reverse=True)
    colors: list[str] = []
    for (r, g, b), _ in ranked:
        colors.append(rgb_to_hex((min(r * 32 + 16, 255), min(g * 32 + 16, 255), min(b * 32 + 16, 255))))
    return colors


def extract_palette(image_path: Path) -> dict:
    colors: list[str] = []
    try:
        colors = _extract_colors_pillow(image_path)
    except Exception:
        colors = _extract_colors_ffmpeg(image_path)
    if not colors:
        colors = _extract_colors_ffmpeg(image_path)
    if not colors:
        colors = [DEFAULT_PALETTE["colors"]["accent2"], DEFAULT_PALETTE["colors"]["accent"]]

    def pick_accent(candidates: list[str]):
        best = None
        best_score = -1.0
        best_sat = 0.0
        for c in candidates:
            r, g, b = [v / 255.0 for v in hex_to_rgb(c)]
            _, l, s = colorsys.rgb_to_hls(r, g, b)
            # Ignore almost-black and almost-white candidates.
            if l < 0.14 or l > 0.92:
                continue
            score = s * (1.0 - abs(l - 0.55) * 1.3)
            if score > best_score:
                best_score, best, best_sat = score, c, s
        return best, best_sat

    accent, accent_sat = pick_accent(colors)
    # Grayscale / black-and-white wallpapers: use a neutral accent instead of
    # inventing a hue (near-black pixels have hue 0, which used to turn red).
    monochrome = accent is None or accent_sat < 0.08

    if monochrome:
        grays = []
        for c in colors[:10]:
            r, g, b = [v / 255.0 for v in hex_to_rgb(c)]
            _, l, s = colorsys.rgb_to_hls(r, g, b)
            if s < 0.12 and 0.55 <= l <= 0.9:
                grays.append((l, c))
        accent = max(grays)[1] if grays else "#CFCFCF"
        accent2 = mix(accent, "#000000", 0.45)
    else:
        accent2 = colors[1] if len(colors) > 1 else adjust(accent, sat=0.8, light=1.2)
        if accent2.lower() == accent.lower():
            accent2 = adjust(accent, sat=0.7, light=1.25)
        # Keep dark-wallpaper accents readable on the dark bar/UI.
        accent = ensure_readable(accent, 0.45)
        accent2 = ensure_readable(accent2, 0.40)

    bg = mix("#0B0B0B", accent, 0.05)
    surface = mix("#151515", accent, 0.07)
    surface_alt = mix("#111111", accent2, 0.06)
    border = mix("#2A2A2A", accent, 0.10)
    fg = "#E6E6E6"
    muted = "#9A9A9A"

    return {
        "name": "asus-generated",
        "wallpaper": str(image_path),
        "colors": {
            "bg": bg, "surface": surface, "surface_alt": surface_alt,
            "fg": fg, "muted": muted, "accent": accent, "accent2": accent2,
            "border": border, "danger": "#E07A7A", "success": "#A8D5A2",
        },
    }


def render_quickshell_theme(palette: dict, palette_path: Path) -> str:
    # NOTE: intentionally static (not color-baked). The generated Theme singleton
    # reads shared/palette.json at runtime and watches it, so changing the
    # wallpaper updates the bar/overlays live without restarting Quickshell.
    return f"""pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// asus reactive theme: colors come from shared/palette.json (generated from
// the wallpaper) and refresh automatically when that file changes.
QtObject {{
    id: theme

    property var _palette: ({{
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
    }})

    function _applyPalette(text) {{
        try {{
            const doc = JSON.parse(text)
            if (doc && doc.colors)
                theme._palette = doc.colors
        }} catch (e) {{
            console.warn("asus theme: invalid palette.json:", e)
        }}
    }}

    // Read the generated palette from disk. Polling is used instead of a file
    // watcher because watchers proved unreliable for in-place rewrites. Reading
    // a tiny JSON file every couple of seconds is cheap.
    property Process paletteReader: Process {{
        command: ["cat", "{palette_path}"]
        stdout: StdioCollector {{
            onStreamFinished: theme._applyPalette(this.text)
        }}
    }}

    property Timer palettePoll: Timer {{
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {{
            if (!theme.paletteReader.running)
                theme.paletteReader.running = true
        }}
    }}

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
}}
"""


def render_hypr_colors(palette: dict) -> str:
    c = palette["colors"]
    def hr(hexv: str) -> str:
        return f"rgb({hexv.lstrip('#').lower()})"
    return f"""# Generated from wallpaper: {palette.get('wallpaper')}
$bg = {hr(c['bg'])}
$surface = {hr(c['surface'])}
$fg = {hr(c['fg'])}
$muted = {hr(c['muted'])}
$accent = {hr(c['accent'])}
$accent2 = {hr(c['accent2'])}
$border = {hr(c['border'])}
"""


def render_kitty_colors(palette: dict) -> str:
    c = palette["colors"]
    return f"""# Generated from wallpaper: {palette.get('wallpaper')}
foreground {c['fg']}
background {c['bg']}
selection_foreground {c['bg']}
selection_background {c['accent']}
cursor {c['accent']}
url_color {c['accent2']}
active_border_color {c['accent']}
inactive_border_color {c['border']}
color0  {c['bg']}
color1  {c['danger']}
color2  {c['success']}
color3  {c['accent']}
color4  {c['accent2']}
color5  #E5A9E5
color6  #8AD4D4
color7  {c['fg']}
color8  {c['muted']}
color9  #F29B9B
color10 #B9E3B4
color11 #F8D46A
color12 #A7C8FF
color13 #F0C2F0
color14 #AEE6E6
color15 #FFFFFF
"""


def render_rofi_theme(palette: dict) -> str:
    c = palette["colors"]
    # rofi rgba needs hex without # in some forms; but #RRGGBBAA works.
    bg = c["bg"] + "CC"
    return f"""/* asus rofi theme (generated from wallpaper) */
* {{
    bg:      {bg};
    bg-alt:  {c['surface']};
    bg-sel:  {c['accent']}22;
    fg:      {c['fg']};
    muted:   {c['muted']};
    accent:  {c['accent']};
    border:  {c['border']};
    background-color: transparent;
    text-color: @fg;
    font: "JetBrains Mono 11";
}}
window {{
    location: center;
    width: 560px;
    border: 1px;
    border-color: @border;
    border-radius: 12px;
    background-color: @bg;
    padding: 14px;
}}
mainbox {{ spacing: 10px; children: [ inputbar, listview ]; }}
inputbar {{
    spacing: 10px;
    padding: 10px 12px;
    border-radius: 8px;
    background-color: @bg-alt;
    children: [ prompt, entry ];
}}
prompt {{ text-color: @accent; }}
entry {{ placeholder: "Buscar..."; placeholder-color: @muted; }}
listview {{ lines: 8; columns: 1; fixed-height: false; spacing: 4px; scrollbar: false; }}
element {{ padding: 8px 10px; border-radius: 8px; }}
element normal.normal, element alternate.normal {{ background-color: transparent; text-color: @fg; }}
element selected.normal {{ background-color: @bg-sel; text-color: @accent; }}
element-text {{ highlight: bold {c['accent']}; }}
"""


def write_file(path: Path, content: str, dry_run: bool) -> None:
    if dry_run:
        print(f"[dry-run] write {path}")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    # Avoid touching unchanged files (notably Theme.qml, which Quickshell
    # watches) so we don't trigger needless reloads.
    if path.exists() and path.read_text() == content:
        return
    path.write_text(content)


def generate(image: Path, config_root: Path, dry_run: bool = False) -> dict:
    palette = extract_palette(image)
    palette_path = config_root / "shared/palette.json"
    write_file(palette_path, json.dumps(palette, indent=2) + "\n", dry_run)
    write_file(config_root / "quickshell/theme/Theme.qml", render_quickshell_theme(palette, palette_path), dry_run)
    write_file(config_root / "hypr/colors.conf", render_hypr_colors(palette), dry_run)
    write_file(config_root / "kitty/colors.conf", render_kitty_colors(palette), dry_run)
    # Also write rofi theme for the current user so accent follows wallpaper.
    rofi_path = Path.home() / ".config/rofi/asus.rasi"
    write_file(rofi_path, render_rofi_theme(palette), dry_run)
    return palette


def main() -> int:
    ap = argparse.ArgumentParser(description="Generate asus theme from wallpaper")
    ap.add_argument("image", help="Path to wallpaper image")
    ap.add_argument("--config-root", default="config", help="Config root to write (default: config)")
    ap.add_argument("--dry-run", action="store_true", help="Print actions without writing")
    args = ap.parse_args()

    image = Path(args.image).expanduser().resolve()
    if not image.exists():
        raise SystemExit(f"Image not found: {image}")
    config_root = Path(args.config_root).expanduser().resolve()
    palette = generate(image, config_root, dry_run=args.dry_run)
    c = palette["colors"]
    print("asus theme generated:")
    print(f"  wallpaper: {palette['wallpaper']}")
    print(f"  accent:    {c['accent']}")
    print(f"  accent2:   {c['accent2']}")
    print(f"  bg:        {c['bg']}")
    if args.dry_run:
        print("  (dry-run: no files written)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
