"""Build compact offline PNGs from Quran.ws's KFGQPC Hafs vector release.

Build dependencies (local only): Pillow and CairoSVG. Their source SVG pages
derive from the King Fahd Complex's 1441H Hafs vector master. Page 1 and 2
use the separately rendered opening spread in assets/data/quran/opening_pages.
"""

from concurrent.futures import ThreadPoolExecutor, as_completed
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tmp/python_deps"))
import cairosvg  # noqa: E402
from PIL import Image  # noqa: E402


VERSION = "v1.1.1"
BASE = f"https://cdn.quran.ws/svg/pages/{VERSION}/hafs-kfqc"
OUTPUT = ROOT / "assets/data/quran/page_images_kfgqpc"
SOURCE = ROOT / "tmp/kfgqpc_svg"
STAGING = ROOT / "tmp/kfgqpc_png"
RECORDS = ROOT / "tmp/kfgqpc_records"


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def valid_svg(path: Path) -> bool:
    try:
        if path.stat().st_size < 50_000:
            return False
        root = ET.parse(path).getroot()
        paths = sum(1 for item in root.iter()
                    if item.tag == "{http://www.w3.org/2000/svg}path")
        return (root.tag == "{http://www.w3.org/2000/svg}svg"
                and root.attrib.get("viewBox") == "0 0 345 550"
                and paths > 0)
    except (FileNotFoundError, OSError, ET.ParseError):
        return False


def valid_png(path: Path, digest: str) -> bool:
    try:
        with Image.open(path) as image:
            if (image.format != "PNG" or image.size != (1920, 3061)
                    or image.mode != "P"):
                return False
            image.verify()
        return sha256(path) == digest
    except (FileNotFoundError, OSError, ValueError):
        return False


def build(page: int) -> dict:
    number = f"{page:03d}"
    svg = SOURCE / f"{number}.svg"
    target = OUTPUT / f"{page}.png"
    record_path = RECORDS / f"{number}.json"
    if record_path.exists():
        record = json.loads(record_path.read_text(encoding="utf-8"))
        if valid_png(target, record["png_sha256"]):
            return record

    if not valid_svg(svg):
        svg.parent.mkdir(parents=True, exist_ok=True)
        partial = svg.with_suffix(".part")
        if not valid_svg(partial):
            partial.unlink(missing_ok=True)
            subprocess.run([
                "curl.exe", "--compressed", "--location", "--fail",
                "--silent", "--show-error", "--retry", "5",
                "--retry-all-errors", "--connect-timeout", "15",
                "--max-time", "90",
                f"{BASE}/{number}.svg", "--output", str(partial),
            ], check=True)
        if not valid_svg(partial):
            raise ValueError(f"Page {page}: invalid or incomplete source SVG")
        partial.replace(svg)

    STAGING.mkdir(parents=True, exist_ok=True)
    raster = STAGING / f"{number}.png"
    cairosvg.svg2png(url=str(svg), write_to=str(raster), output_width=1920)
    with Image.open(raster) as rendered:
        background = Image.new("RGBA", rendered.size, "white")
        background.alpha_composite(rendered.convert("RGBA"))
        indexed = background.convert("RGB").quantize(colors=16)
    if indexed.size != (1920, 3061):
        raise ValueError(f"Page {page}: unexpected output dimensions {indexed.size}")
    target.parent.mkdir(parents=True, exist_ok=True)
    staged_png = STAGING / f"{number}.indexed.png"
    indexed.save(staged_png, format="PNG", optimize=True)
    staged_png.replace(target)
    raster.unlink()
    record = {
        "page": page,
        "source_sha256": sha256(svg),
        "png_sha256": sha256(target),
        "bytes": target.stat().st_size,
        "width": 1920,
        "height": 3061,
    }
    record_path.parent.mkdir(parents=True, exist_ok=True)
    record_path.write_text(json.dumps(record, sort_keys=True), encoding="utf-8")
    return record


def main() -> None:
    records = []
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = {pool.submit(build, page): page for page in range(3, 605)}
        for count, future in enumerate(as_completed(futures), start=1):
            records.append(future.result())
            if count % 50 == 0 or count == 602:
                print(f"Built {count}/602 KFGQPC pages", flush=True)
    records.sort(key=lambda item: item["page"])
    manifest = {"source": BASE, "edition": "Hafs 1441H", "pages": records}
    (OUTPUT / "manifest.json").write_text(
        json.dumps(manifest, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
