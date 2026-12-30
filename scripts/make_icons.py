#!/usr/bin/env python3
"""Generate Zen Browser for HarmonyOS launcher assets.

The Zen mark is three concentric rings on a dark plate (dark #202020, paper
#F2F0E3), matching the public Zen Browser brand asset used on the project site.
This script draws the mark from primitives so the generated PNGs are original
rasterizations and can be regenerated without ImageMagick or Cairo.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DARK = (32, 32, 32, 255)
PAPER = (242, 240, 227, 255)
SIZE = 1024
SCALE = 4
START_ICON_SIZE = 144


def draw_rings(draw: ImageDraw.ImageDraw, canvas_size: int, supersample: int = 1) -> None:
    """Draw the three Zen rings centered on a supersampled square canvas."""
    # Geometry is authored for a 1024 canvas and scaled to the requested size.
    factor = (canvas_size / 1024.0) * supersample
    cx = cy = canvas_size * supersample / 2.0
    rings = (
        (340, 70),
        (225, 51),
        (129, 31),
    )
    for radius, stroke in rings:
        r = radius * factor
        width = max(1, round(stroke * factor))
        draw.ellipse(
            (cx - r, cy - r, cx + r, cy + r),
            outline=PAPER,
            width=width,
        )


def render_foreground() -> Image.Image:
    canvas = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    draw_rings(draw, SIZE, SCALE)
    return canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def render_start_icon() -> Image.Image:
    scale = 8
    canvas = Image.new("RGBA", (START_ICON_SIZE * scale, START_ICON_SIZE * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    radius = 32 * scale
    draw.rounded_rectangle(
        (0, 0, START_ICON_SIZE * scale - 1, START_ICON_SIZE * scale - 1),
        radius=radius,
        fill=DARK,
    )
    draw_rings(draw, START_ICON_SIZE, scale)
    return canvas.resize((START_ICON_SIZE, START_ICON_SIZE), Image.Resampling.LANCZOS)


def main() -> None:
    background = Image.new("RGBA", (SIZE, SIZE), DARK)
    foreground = render_foreground()
    start_icon = render_start_icon()

    targets = [
        ROOT / "AppScope" / "resources" / "base" / "media",
        ROOT / "entry" / "src" / "main" / "resources" / "base" / "media",
    ]
    for target in targets:
        target.mkdir(parents=True, exist_ok=True)
        background.save(target / "background.png")
        foreground.save(target / "foreground.png")
        start_icon.save(target / "startIcon.png")
    print(f"wrote launcher assets to {', '.join(str(t) for t in targets)}")


if __name__ == "__main__":
    main()
