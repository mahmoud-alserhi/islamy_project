"""Download the compact, offline Madinah mushaf page set."""

from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
import struct
import time
from urllib.request import urlopen


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/data/quran/page_images"
SOURCE = "https://raw.githubusercontent.com/Miftah-Fentaw/Quran_webp/main/png"
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def valid_png(path: Path) -> bool:
    if not path.exists() or path.stat().st_size < 20_000:
        return False
    with path.open("rb") as stream:
        header = stream.read(24)
    if not header.startswith(PNG_SIGNATURE) or header[12:16] != b"IHDR":
        return False
    width, height = struct.unpack(">II", header[16:24])
    return width >= 400 and height >= 600


def download(page: int) -> int:
    target = OUTPUT / f"{page}.png"
    if valid_png(target):
        return page
    url = f"{SOURCE}/{page}.png"
    for attempt in range(4):
        try:
            with urlopen(url, timeout=90) as response:
                data = response.read()
            temporary = target.with_suffix(".part")
            temporary.write_bytes(data)
            if not valid_png(temporary):
                raise ValueError(f"Invalid PNG for page {page}")
            temporary.replace(target)
            return page
        except Exception:
            if attempt == 3:
                raise
            time.sleep(2 * (attempt + 1))
    raise AssertionError("unreachable")


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=16) as pool:
        futures = [pool.submit(download, page) for page in range(1, 605)]
        for count, future in enumerate(as_completed(futures), start=1):
            future.result()
            if count % 50 == 0 or count == 604:
                print(f"Verified {count}/604 pages", flush=True)


if __name__ == "__main__":
    main()
