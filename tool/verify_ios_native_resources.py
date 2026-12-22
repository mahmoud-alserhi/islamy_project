"""Check native iOS resources before invoking Xcode."""

from pathlib import Path
import plistlib
import struct


ROOT = Path(__file__).resolve().parents[1]
IOS = ROOT / "ios"


def read_plist(relative):
    return plistlib.loads((IOS / relative).read_bytes())


def require(condition, message):
    if not condition:
        raise SystemExit(message)


runner_group = read_plist("Runner/Runner.entitlements")[
    "com.apple.security.application-groups"
]
widget_group = read_plist("PrayerWidget/PrayerWidget.entitlements")[
    "com.apple.security.application-groups"
]
require(runner_group == widget_group == ["group.app.islamy.prayers"],
        "Runner and PrayerWidget App Groups differ")

for target in ("Runner", "PrayerWidget"):
    manifest = read_plist(f"{target}/PrivacyInfo.xcprivacy")
    require(manifest.get("NSPrivacyTracking") is False,
            f"{target} privacy tracking declaration is missing")
    reasons = manifest.get("NSPrivacyAccessedAPITypes", [])
    require(any(
        item.get("NSPrivacyAccessedAPIType") ==
        "NSPrivacyAccessedAPICategoryUserDefaults"
        and "1C8F.1" in item.get("NSPrivacyAccessedAPITypeReasons", [])
        for item in reasons
    ), f"{target} is missing its App Group UserDefaults reason")

project = (IOS / "Runner.xcodeproj/project.pbxproj").read_text()
for resource in (
    "Runner PrivacyInfo.xcprivacy in Resources",
    "Widget PrivacyInfo.xcprivacy in Resources",
    "adhan_cc0.caf in Resources",
):
    require(resource in project, f"Xcode target is missing {resource}")

sound = (IOS / "Runner/adhan_cc0.caf").read_bytes()
require(sound[:4] == b"caff", "iOS notification sound is not CAF")
sample_rate = bytes_per_packet = frames_per_packet = audio_bytes = None
offset = 8
while offset + 12 <= len(sound):
    kind = sound[offset:offset + 4]
    length = struct.unpack_from(">Q", sound, offset + 4)[0]
    chunk = offset + 12
    require(chunk + length <= len(sound), "Invalid CAF chunk length")
    if kind == b"desc":
        sample_rate = struct.unpack_from(">d", sound, chunk)[0]
        require(sound[chunk + 8:chunk + 12] == b"lpcm",
                "iOS notification sound must be linear PCM")
        bytes_per_packet = struct.unpack_from(">I", sound, chunk + 16)[0]
        frames_per_packet = struct.unpack_from(">I", sound, chunk + 20)[0]
    elif kind == b"data":
        audio_bytes = length - 4
    offset = chunk + length
require(all((sample_rate, bytes_per_packet, frames_per_packet, audio_bytes)),
        "Incomplete CAF description")
duration = audio_bytes / bytes_per_packet * frames_per_packet / sample_rate
require(0 < duration < 30, f"iOS notification sound is {duration:.2f}s")

print(f"Verified iOS privacy, App Group, and {duration:.2f}s notification sound")
