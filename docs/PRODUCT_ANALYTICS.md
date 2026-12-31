# Product analytics

`ProductAnalytics` records a fixed list of product events from the main flows: tab navigation, Mushaf reading (including resume, surah selection, pages, commentary, and source information), prayer settings, Qiblah, Azkar, Tasbeeh, personal reminders, the dhikr strip, the khatma plan, the prayer log, first-run setup, widget settings, language, and privacy. Event names are defined in `lib/core/analytics/product_analytics.dart`.

Measurement is off by default. The user can enable it in **More → Privacy → Product analytics**, copy the local JSON summary, or disable it to erase all counts. The app stores daily event totals for up to 30 days in `SharedPreferences`. It does not record free-form text, Quran content, search queries, coordinates, device identifiers, exact event times, or event properties. No analytics are uploaded.

The JSON report has `schema: 1` and a `counts` map keyed by `YYYY-MM-DD/eventName`. Counts represent feature use on one device. They are not unique users or cross-device retention. If a central analytics provider is added, it needs a reviewed data contract, privacy disclosure, and explicit consent handling before any upload is enabled.
