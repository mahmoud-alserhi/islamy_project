#!/usr/bin/env bash
set -euo pipefail

app="${1:-build/ios/iphonesimulator/Runner.app}"
artifact_dir="${2:-build/ios/smoke}"
test -d "$app"
mkdir -p "$artifact_dir"

device_info="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime, entries in reversed(list(devices.items())):
    if "iOS" not in runtime:
        continue
    for device in entries:
        if device.get("isAvailable", True) and device["name"].startswith("iPhone"):
            print(device["udid"] + "|" + device["name"] + "|" + device["state"])
            sys.exit(0)
sys.exit("No available iPhone simulator found")
')"
IFS='|' read -r device_id device_name device_state <<< "$device_info"
echo "iOS simulator: $device_name ($device_id)"

if [[ "$device_state" != "Booted" ]]; then
  xcrun simctl boot "$device_id"
fi
xcrun simctl bootstatus "$device_id" -b

capture_failure() {
  echo "iOS simulator launch check failed; capturing diagnostic screenshot" >&2
  xcrun simctl io "$device_id" screenshot "$artifact_dir/failure.png" >/dev/null 2>&1 || true
}
trap capture_failure ERR

bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")"
test -n "$bundle_id"
xcrun simctl install "$device_id" "$app"
launch_output="$(xcrun simctl launch --terminate-running-process "$device_id" "$bundle_id")"
echo "$launch_output"
if [[ ! "$launch_output" =~ :[[:space:]]*([0-9]+)$ ]]; then
  echo "Could not read the launched app process ID" >&2
  capture_failure
  exit 1
fi
app_pid="${BASH_REMATCH[1]}"

sleep 8
xcrun simctl io "$device_id" screenshot "$artifact_dir/launch.png"
test -s "$artifact_dir/launch.png"
if ! xcrun simctl spawn "$device_id" /bin/ps -p "$app_pid" -o pid= | grep -q "$app_pid"; then
  echo "Islamy exited shortly after launch" >&2
  capture_failure
  exit 1
fi

# The first launch shows the one-time setup page. Skip it for the home screens.
xcrun simctl terminate "$device_id" "$bundle_id" || true
xcrun simctl spawn "$device_id" defaults write "$bundle_id" flutter.setup_done_v1 -bool true

# Arabic home in light and dark, launched through the device language.
for appearance in light dark; do
  xcrun simctl ui "$device_id" appearance "$appearance"
  xcrun simctl launch --terminate-running-process "$device_id" "$bundle_id" \
    -AppleLanguages "(ar)" -AppleLocale ar
  sleep 8
  xcrun simctl io "$device_id" screenshot "$artifact_dir/arabic-$appearance.png"
  test -s "$artifact_dir/arabic-$appearance.png"
done
xcrun simctl ui "$device_id" appearance light
trap - ERR
echo "Islamy remained running after launch; screenshot: $artifact_dir/launch.png"
