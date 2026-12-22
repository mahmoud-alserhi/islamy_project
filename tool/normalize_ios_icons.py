"""Remove alpha from the existing iOS icon set without altering its artwork.

Requires Pillow. The original Islamy logo stays in assets/images/logoApp.png.
"""

import json
from pathlib import Path

from PIL import Image


ICON_DIR = Path(__file__).resolve().parents[1] / "ios/Runner/Assets.xcassets/AppIcon.appiconset"


def main() -> None:
    entries = json.loads((ICON_DIR / "Contents.json").read_text(encoding="utf-8"))["images"]
    for entry in entries:
        if not (filename := entry.get("filename")):
            continue
        path = ICON_DIR / filename
        with Image.open(path) as source:
            rgba = source.convert("RGBA")
            opaque = Image.new("RGB", rgba.size, "white")
            opaque.paste(rgba, mask=rgba.getchannel("A"))
            opaque.save(path, format="PNG", optimize=True)
        print(f"Normalized {filename}")


if __name__ == "__main__":
    main()
