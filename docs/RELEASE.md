# Publishing Islamy

## Before the first upload

These need the owner. Nobody else can settle them.

- [ ] **Content rights.** The Quran text, tafsir and azkar files come from a repository without a licence file. Get its maintainer's written terms. See `assets/data/SOURCES.md`.
- [ ] **Religious review.** Have a qualified person read the azkar, the dhikr strip and the fasting reminders.
- [ ] **Nasser Al-Qatami's adhan.** Store bundles leave this recording out. Only with written permission, build with `-PlicensedAudio` as shown below.
- [ ] **Privacy page.** Host `web/privacy.html` at a public address and use that address in both stores.
- [ ] **Real phones.** Let the adhan ring overnight on at least one Samsung or Xiaomi phone and one iPhone.

## Android

1. Create the upload key once. The script asks you for a password. Back up the key file and password.

   ```powershell
   powershell -ExecutionPolicy Bypass -File tool/create_upload_key.ps1
   ```

2. Raise `version` in `pubspec.yaml`. The number after `+` must grow with every upload.
3. Build the bundle:

   ```bash
   flutter build appbundle --release
   ```

   Then check it with `python tool/verify_store_bundle.py`. GitHub runs the same build and check on every push. If the build runs out of memory, close Chrome and other large programs first.

   With the Al-Qatami permission in hand, use `flutter build appbundle --release --android-project-arg=licensedAudio=true`.

4. Upload `build/app/outputs/bundle/release/app-release.aab` to the internal testing track first.

Without `android/key.properties` the bundle is signed with a debug key, and Google Play refuses it.

### Play Console answers

Check each one against the current form.

**Data safety:** no data collected and none shared. Location, steps, reading progress and settings are processed and kept on the device. The release app has no internet permission.

**Ads:** none. **Account:** none. **Target audience:** general.

**Exact alarms (`USE_EXACT_ALARM`):**
> The app is a prayer alarm. The user turns on the adhan, which must sound at the exact start of each prayer, including when the phone is idle.

If Google refuses this, remove `USE_EXACT_ALARM`, drop `maxSdkVersion` from `SCHEDULE_EXACT_ALARM`, and retest the adhan.

**Foreground services.** Each asks for a short screen recording.

| Type | Text |
| --- | --- |
| `mediaPlayback` | Plays the adhan the user turned on at prayer time. A notification with a stop button stays visible. |
| `health` | Counts steps for the optional prayer widget after the user turns it on and grants activity recognition. |
| `specialUse` | Shows an optional silent dhikr strip for a few seconds after unlock and at the interval the user picks. Off by default. |

**Display over other apps:** used only for the dhikr strip, which the user turns on.

**Health apps:** declare activity and fitness, for the step count in the widget.

## iOS

Needs a Mac with Xcode and a paid Apple Developer account.

1. Open `ios/Runner.xcworkspace`, choose your team for Runner and the widget, and register their App Group.
2. Run `flutter build ipa --release`, then upload with Transporter or Xcode.
3. App Privacy: **Data Not Collected**. The app uses no encryption of its own, and `Info.plist` already says so.
4. Review note:

   > No account is needed. Allow location or choose a city on the Prayer tab. The adhan is a local notification. All content is bundled and works offline.

## Every release

- [ ] `flutter analyze` and all tests pass, and the iOS workflow is green.
- [ ] `python tool/verify_kfgqpc_mushaf.py` passes.
- [ ] The adhan, the Qiblah and the widgets were tried on a real phone.
- [ ] Store screenshots match this version.
