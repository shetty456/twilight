"""Generate Sneha launcher and web assets from one simple heart mark.

Run from any directory with: python3 apps/sneha/tool/generate_brand_icons.py
Requires Pillow only when regenerating assets; Flutter builds use the PNGs.
"""

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
RED = (211, 49, 78, 255)
CREAM = (255, 248, 246, 255)
SCALE = 4


def heart(canvas_size: int, width_fraction: float, transparent: bool = False):
    size = canvas_size * SCALE
    background = (0, 0, 0, 0) if transparent else CREAM
    image = Image.new("RGBA", (size, size), background)
    points = []
    heart_width = size * width_fraction
    for step in range(2000):
        t = step * 2 * math.pi / 2000
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        points.append((size / 2 + x / 32 * heart_width,
                       size / 2 - (y + 2.0) / 32 * heart_width))
    ImageDraw.Draw(image).polygon(points, fill=RED)
    return image.resize((canvas_size, canvas_size), Image.Resampling.LANCZOS)


def save(image: Image.Image, destination: Path, size: int, opaque: bool = True):
    destination.parent.mkdir(parents=True, exist_ok=True)
    resized = image.resize((size, size), Image.Resampling.LANCZOS)
    if opaque:
        resized = resized.convert("RGB")
    resized.save(destination, "PNG", optimize=True)


def main():
    master = heart(1024, 0.56)
    source = ROOT / "assets" / "branding" / "sneha-heart-1024.png"
    save(master, source, 1024)

    android = ROOT / "android" / "app" / "src" / "main" / "res"
    for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96,
                          "xxhdpi": 144, "xxxhdpi": 192}.items():
        save(master, android / f"mipmap-{density}" / "ic_launcher.png", size)
    save(heart(432, 0.43, transparent=True),
         android / "drawable-nodpi" / "sneha_launcher_foreground.png", 432,
         opaque=False)

    icon_set = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    contents = json.loads((icon_set / "Contents.json").read_text())
    for entry in contents["images"]:
        filename = entry.get("filename")
        if filename:
            point_size = float(entry["size"].split("x")[0])
            scale = float(entry["scale"].rstrip("x"))
            save(master, icon_set / filename, round(point_size * scale))

    web = ROOT / "web"
    for filename, size, fraction in [
        ("icons/Icon-192.png", 192, 0.63),
        ("icons/Icon-512.png", 512, 0.63),
        ("icons/Icon-maskable-192.png", 192, 0.54),
        ("icons/Icon-maskable-512.png", 512, 0.54),
        ("favicon.png", 64, 0.72),
    ]:
        save(heart(size, fraction), web / filename, size)

    launch_set = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    for scale in (1, 2, 3):
        canvas = Image.new("RGBA", (168 * scale, 185 * scale), (0, 0, 0, 0))
        mark = heart(112 * scale, 0.72, transparent=True)
        canvas.alpha_composite(mark, ((canvas.width - mark.width) // 2,
                                      (canvas.height - mark.height) // 2))
        suffix = "" if scale == 1 else f"@{scale}x"
        canvas.save(launch_set / f"LaunchImage{suffix}.png", "PNG", optimize=True)


if __name__ == "__main__":
    main()
