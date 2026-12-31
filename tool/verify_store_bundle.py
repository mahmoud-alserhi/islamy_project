"""Check an Android app bundle before it goes to Google Play."""

from collections import Counter
import re
import sys
import zipfile

LIMIT_MB = 200  # Google Play's compressed download limit for the base module.
PRIVATE = re.compile(r"qatami|alkatamy|avenir", re.IGNORECASE)
ABIS = ("arm64-v8a", "armeabi-v7a")


def main(path: str) -> None:
    sizes: Counter[str] = Counter()
    with zipfile.ZipFile(path) as bundle:
        for item in bundle.infolist():
            if PRIVATE.search(item.filename):
                raise SystemExit(f"Not licensed for release: {item.filename}")
            if item.filename.startswith(("BUNDLE-METADATA", "META-INF")):
                continue
            library = re.match(r"base/lib/([^/]+)/", item.filename)
            sizes[library.group(1) if library else "shared"] += item.compress_size
        manifest = bundle.read("base/manifest/AndroidManifest.xml")
        # The recording can also be renamed by resource shrinking, so size counts too.
        sounds = [i for i in bundle.infolist() if i.filename.startswith("base/res/") and i.filename.endswith((".mp3", ".ogg", ".wav"))]
    if b"android.permission.INTERNET" in manifest:
        raise SystemExit("The release must not ask for network access")
    if any(sound.file_size > 1_000_000 for sound in sounds):
        raise SystemExit(f"Unexpected long recording: {[s.filename for s in sounds]}")
    for abi in ABIS:
        if abi not in sizes:
            raise SystemExit(f"Missing native code for {abi}")
        total = (sizes["shared"] + sizes[abi]) / 1_000_000
        print(f"{abi}: about {total:.0f} MB per phone (limit {LIMIT_MB} MB)")
        if total > LIMIT_MB:
            raise SystemExit("Too large for Google Play")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1
         else "build/app/outputs/bundle/release/app-release.aab")
