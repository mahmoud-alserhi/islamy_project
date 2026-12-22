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
- Adhan recording: user-supplied `naser-alkatamy.mp3` on 2026-10-28.
  Its SHA-256 is `F96B3A43D53ABA19E8D48B77EA675D8840A585D107ADA65315B82602488CB3FD`.
  Android uses the complete recording. iOS uses a 29-second CAF excerpt
  because custom notification sounds must be shorter than 30 seconds.
