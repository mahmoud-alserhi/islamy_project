"""Open the release APK on an emulator, visit the main screens and take pictures."""

from pathlib import Path
import re
import subprocess
import sys
import time

APP = "com.mahmoudalserhi.islamy"
APK = sys.argv[1] if len(sys.argv) > 1 else "build/app/outputs/flutter-apk/app-release.apk"
SHOTS = Path("build/android-smoke")


def adb(*args: str, binary: bool = False, check: bool = True):
    result = subprocess.run(["adb", *args], capture_output=True, timeout=240)
    if check and result.returncode:
        raise SystemExit(f"adb {args[0]} failed: {result.stdout[-400:]}{result.stderr[-400:]}")
    return result.stdout if binary else result.stdout.decode("utf-8", "replace")


def screen() -> str:
    adb("shell", "rm", "-f", "/sdcard/u.xml", check=False)
    adb("shell", "uiautomator", "dump", "/sdcard/u.xml", check=False)
    return adb("shell", "cat", "/sdcard/u.xml", check=False)


def find(text: str, seconds: int = 40):
    """The centre of the first element that contains the text."""
    until = time.time() + seconds
    while time.time() < until:
        for node in re.findall(r"<node [^>]*>", screen()):
            words = " ".join(re.findall(r'(?:text|content-desc|class)="([^"]*)"', node))
            box = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node)
            if text in words and box:
                left, top, right, bottom = map(int, box.groups())
                return (left + right) // 2, (top + bottom) // 2
        time.sleep(1)
    picture("failure")
    print(re.findall(r'(?:text|content-desc)="([^"]+)"', screen()))
    raise SystemExit(f"Not on screen: {text}")


def tap(text: str) -> None:
    x, y = find(text)
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(2)


def picture(name: str) -> None:
    SHOTS.mkdir(parents=True, exist_ok=True)
    (SHOTS / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p", binary=True))


def back() -> None:
    adb("shell", "input", "keyevent", "BACK")
    time.sleep(2)


def main() -> None:
    adb("install", "-r", APK)
    adb("shell", "pm", "grant", APP, "android.permission.POST_NOTIFICATIONS", check=False)
    adb("logcat", "-c")
    adb("shell", "am", "start", "-W", "-n", f"{APP}/.MainActivity")
    find("Set up Islamy")
    picture("1-setup")
    tap("Start")
    find("More")
    picture("2-home")

    tap("More")
    tap("Hijri calendar")
    find("Coming up")
    picture("3-calendar")
    back()
    tap("Prayer calculation")
    find("Hanafi Asr")
    picture("4-calculation")
    back()

    tap("Mushaf")
    tap("android.widget.EditText")  # The dump leaves out hint text.
    adb("shell", "input", "text", "ever-living")
    find("Verses:")
    adb("shell", "input", "keyevent", "111")  # Escape closes the keyboard.
    time.sleep(2)
    picture("5-verse-search")

    if not adb("shell", "pidof", APP, check=False).strip():
        raise SystemExit("The app is no longer running")
    log = adb("logcat", "-d", "-s", "AndroidRuntime:E", "flutter:E")
    if "FATAL" in log or "Unhandled Exception" in log:
        raise SystemExit(log[-3000:])
    print("Opened setup, home, calendar, calculation and verse search without a crash")


if __name__ == "__main__":
    main()
