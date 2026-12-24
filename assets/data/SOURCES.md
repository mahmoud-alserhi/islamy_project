# Offline content sources

- Quran Arabic and English verse files, Tafsir Al-Muyassar, and Azkar:
  https://github.com/mohammed-2-5/islamic-library-data
- The repository describes its files as free and open source but does not
  currently include an explicit licence file. Confirm redistribution terms
  with its maintainer before publishing the app.
- Quran text: 114 chapters and 6,236 verses in each language.
- Tafsir Al-Muyassar: 6,236 entries. Tafsir text is attributed to
  The King Fahd Glorious Qur'an Printing Complex:
  https://qurancomplex.gov.sa/quran-dev/
- The app includes a local copy of these data files. No user account or
  network connection is required to read them.
- Completed after-prayer and sleep remembrances were checked against
  https://sunnah.com/ibnmajah:928 and https://sunnah.com/hisn:102.
  The evening remembrance in `azkar/morning_evening.json` matches the full
  wording already present in the local `azkar/azkar-masaa.json` collection.
- The 604 Madinah mushaf page layout files in `quran/pages/` come from
  https://github.com/ouryhamdalaye/madinah-mushaf-json (CC BY-SA 4.0).
  Its full license is bundled at `quran/pages/LICENSE`.
- The Amiri typeface is from https://github.com/google/fonts/tree/main/ofl/amiri
  and is licensed under the SIL Open Font License 1.1.
- Compact illustrated mushaf page images are from
  https://github.com/Miftah-Fentaw/Quran-Images (MIT; see `quran/page_images/LICENSE`).
  The source credits GovarJabbar/Quran-PNG as the high-resolution origin.
- Adhan recordings: this repository bundles only the short `adhan_cc0` alert
  (Android `res/raw`, iOS `Runner`).
- Private builds may add a full recording at
  `android/app/src/privateAudio/res/raw/adhan_qatami.mp3`. The folder is ignored
  by git because no redistribution licence is on file: get written permission
  from the rights holder before publishing a build that contains it. Without the
  file the app hides that voice and uses the bundled alert.
  Current local file: the user-supplied `naser-alkatamy.mp3` of 2026-10-28,
  SHA-256 `F96B3A43D53ABA19E8D48B77EA675D8840A585D107ADA65315B82602488CB3FD`.
- Short adhkar in `lib/features/azkar/data/dhikr_strip.dart` are widely narrated
  phrases. The Quranic ones are checked against the bundled text in
  `test/daily_practice_test.dart`. Have a qualified reviewer read the list
  before publishing.
