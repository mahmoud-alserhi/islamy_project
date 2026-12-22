"""Render the fixed Hafs39 vector edition as complete, offline mushaf pages.

Install Pillow for this build tool, then run with --pages 1 3 604 for a visual
sample or without --pages for the full 604 pages. The app does not need Pillow.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tmp" / "python_deps"))
from PIL import Image  # noqa: E402


COMMIT = "a6f52f8b05fa28cdffb637cbbab0ed30515bbeb2"
SOURCE = ("https://raw.githubusercontent.com/MushafAlMadinahVector/"
          f"MushafAlMadinahVector/{COMMIT}")
OUTPUT = ROOT / "assets/data/quran/page_images_hafs39"
TEMP = ROOT / "tmp/vector_mushaf"
RECORDS = TEMP / "records"


def download(url: str, target: Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        "curl.exe", "--location", "--fail", "--silent", "--show-error",
        "--retry", "5", "--retry-all-errors", "--connect-timeout", "20",
        "--max-time", "120", "--continue-at", "-", url,
        "--output", str(target),
    ], check=True)


def valid_page(path: Path) -> bool:
    try:
        with Image.open(path) as image:
            return (image.format == "PNG" and image.width >= 1000
                    and image.height >= 1600 and image.verify() is None)
    except (OSError, ValueError):
        return False


def valid_source(path: Path) -> bool:
    if not path.exists() or path.stat().st_size < 20000:
        return False
    if path.read_bytes()[:5] != b"%PDF-":
        return False
    inspection = subprocess.run(["pdfinfo", str(path)], capture_output=True)
    return inspection.returncode == 0 and b"Pages:           1" in inspection.stdout


def build(page: int) -> dict:
    number = f"{page:03d}"
    target = OUTPUT / f"{page}.png"
    record = RECORDS / f"{number}.json"
    if valid_page(target) and record.exists():
        return json.loads(record.read_text(encoding="utf-8"))

    source = TEMP / "ai" / f"{number}.ai"
    url = f"{SOURCE}/quran-pages/{number}___Hafs39__DM.ai"
    if not valid_source(source):
        download(url, source)
    if not valid_source(source):
        raise ValueError(f"Page {page} is not a complete PDF-compatible vector")
    source_hash = hashlib.sha256(source.read_bytes()).hexdigest()
    rendered = TEMP / "renders" / f"{number}"
    rendered.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        "pdftoppm", "-f", "1", "-singlefile", "-r", "450", "-png",
        str(source), str(rendered),
    ], check=True, stdout=subprocess.DEVNULL)
    raster = rendered.with_suffix(".png")
    with Image.open(raster) as original:
        image = original.convert("RGB")
    mask = image.convert("L").point(lambda value: 255 if value < 248 else 0)
    bounds = mask.getbbox()
    if bounds is None:
        raise ValueError(f"Page {page} rendered blank")
    margin = 50
    left, top, right, bottom = bounds
    image = image.crop((max(0, left - margin), max(0, top - margin),
                        min(image.width, right + margin),
                        min(image.height, bottom + margin)))
    if image.width < 1000 or image.height < 1600:
        raise ValueError(f"Page {page} rendered too small: {image.size}")
    target.parent.mkdir(parents=True, exist_ok=True)
    staged = target.with_suffix(".part.png")
    image.save(staged, format="PNG", compress_level=6)
    staged.replace(target)
    details = {
        "page": page,
        "source_sha256": source_hash,
        "png_sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        "width": image.width,
        "height": image.height,
    }
    record.parent.mkdir(parents=True, exist_ok=True)
    record.write_text(json.dumps(details, sort_keys=True), encoding="utf-8")
    source.unlink()
    raster.unlink()
    return details


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pages", type=int, nargs="+")
    parser.add_argument("--workers", type=int, default=4)
    args = parser.parse_args()
    pages = args.pages or list(range(1, 605))
    if any(page < 1 or page > 604 for page in pages):
        parser.error("Page numbers must be within 1..604")
    if shutil.which("pdftoppm") is None:
        parser.error("pdftoppm is required to render PDF-compatible AI files")
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(build, page) for page in pages]
        for count, future in enumerate(as_completed(futures), start=1):
            details = future.result()
            if count % 25 == 0 or count == len(pages):
                print(f"Verified {count}/{len(pages)}; latest page {details['page']}",
                      flush=True)
    if len(pages) == 604:
        all_records = [json.loads((RECORDS / f"{page:03d}.json").read_text(
            encoding="utf-8")) for page in range(1, 605)]
        (OUTPUT / "manifest.json").write_text(json.dumps({
            "source": SOURCE, "edition": "Hafs39", "pages": all_records,
        }, ensure_ascii=False, indent=2), encoding="utf-8")
        license_file = OUTPUT / "LICENSE"
        download(f"{SOURCE}/LICENSE", license_file)


if __name__ == "__main__":
    main()
