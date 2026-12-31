"""Verify every bundled Hafs page and the two opening pages before release."""

import hashlib
import json
from pathlib import Path
import struct


ROOT = Path(__file__).resolve().parents[1]
PAGES = ROOT / "assets/data/quran/page_images_kfgqpc"
OPENING = ROOT / "assets/data/quran/opening_pages"
PNG_HEADER = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR"
PNG_END = b"\x00\x00\x00\x00IEND\xaeB`\x82"
OPENING_HASHES = {
    1: "70a7bcde9f97f9e68aa317b0633e8108d6735b1b7ebaafaeda1aa53dedaab130",
    2: "b1c380054cb980ba07e34a515044f6a8c78ab11e72f71a5479eb2c44519d0436",
}


def check_png(path: Path, size: tuple[int, int], digest: str) -> None:
    with path.open("rb") as stream:
        header = stream.read(24)
        stream.seek(-12, 2)
        ending = stream.read(12)
    if not header.startswith(PNG_HEADER) or ending != PNG_END:
        raise ValueError(f"Invalid PNG: {path}")
    if struct.unpack(">II", header[16:24]) != size:
        raise ValueError(f"Wrong dimensions: {path}")
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Checksum changed: {path}")


def main() -> None:
    manifest = json.loads((PAGES / "manifest.json").read_text(encoding="utf-8"))
    if manifest["source"] != (
            "https://cdn.quran.ws/svg/pages/v1.1.1/hafs-kfqc"):
        raise ValueError("Unexpected Mushaf source release")
    records = manifest["pages"]
    if [record["page"] for record in records] != list(range(3, 605)):
        raise ValueError("Expected interior pages 3 through 604 in order")
    actual = {path.name for path in PAGES.glob("*.png")}
    expected = {f"{page}.png" for page in range(3, 605)}
    if actual != expected:
        raise ValueError(f"Missing: {expected - actual}; extra: {actual - expected}")
    for record in records:
        path = PAGES / f"{record['page']}.png"
        if path.stat().st_size != record["bytes"]:
            raise ValueError(f"Wrong byte length: {path}")
        check_png(path, (1920, 3061), record["png_sha256"])
    for page, digest in OPENING_HASHES.items():
        check_png(OPENING / f"{page}.png", (1428, 1971), digest)
    print("Verified 604 licensed high-resolution Mushaf pages")


if __name__ == "__main__":
    main()
