"""Check iOS icon dimensions and that each PNG is fully opaque RGB."""

import json
import struct
from pathlib import Path


ICON_DIR = Path(__file__).resolve().parents[1] / "ios/Runner/Assets.xcassets/AppIcon.appiconset"


def main() -> None:
    entries = json.loads((ICON_DIR / "Contents.json").read_text(encoding="utf-8"))["images"]
    checked = 0
    for entry in entries:
        filename = entry.get("filename")
        if not filename:
            continue
        path = ICON_DIR / filename
        data = path.read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n", f"Not a PNG: {filename}"
        width, height = struct.unpack(">II", data[16:24])
        expected = round(float(entry["size"].split("x")[0]) * int(entry["scale"][0]))
        assert (width, height) == (expected, expected), f"Wrong size: {filename}"
        assert data[24] == 8 and data[25] == 2, f"Expected opaque 8-bit RGB: {filename}"
        offset = 8
        while offset < len(data):
            length = struct.unpack(">I", data[offset : offset + 4])[0]
            chunk_type = data[offset + 4 : offset + 8]
            assert chunk_type != b"tRNS", f"Transparent color in {filename}"
            offset += 12 + length
        checked += 1
    assert checked == len(entries), "Every icon entry must have a PNG"
    print(f"Verified {checked} opaque iOS app icons")


if __name__ == "__main__":
    main()
