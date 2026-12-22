import AppIntents
import CoreMotion
import SwiftUI
import UIKit
import WidgetKit

private let appGroup = "group.app.islamy.prayers"
private let pedometer = CMPedometer()

private func usesArabic(_ defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) -> Bool {
    (defaults?.string(forKey: "app_language") ?? Locale.current.languageCode) == "ar"
}

private func dayKey(_ prefix: String) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    return "\(prefix)_\(formatter.string(from: Date()))"
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let prayer: String
    let time: String
    let battery: Int?
    let steps: Int?
    let istighfar: Int?
}

struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), prayer: usesArabic() ? "الفجر" : "Fajr",
                    time: "05:00", battery: nil, steps: nil, istighfar: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        makeEntry(completion: completion)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        makeEntry { entry in
            let defaults = UserDefaults(suiteName: appGroup)
            let arabic = usesArabic(defaults)
            let now = Int(entry.date.timeIntervalSince1970 * 1000)
            let transitions = [0, 2, 3, 4, 5, 6].compactMap { index -> Date? in
                let epoch = defaults?.integer(forKey: "prayer_\(index)_epoch") ?? 0
                guard epoch > now else { return nil }
                return Date(timeIntervalSince1970: Double(epoch) / 1000 + 1)
            }.sorted()
            let entries = [entry] + transitions.map { date in
                let details = self.prayerDetails(at: date, defaults: defaults, arabic: arabic)
                return PrayerEntry(date: date, prayer: details.0, time: details.1,
                                   battery: entry.battery, steps: entry.steps,
                                   istighfar: entry.istighfar)
            }
            completion(Timeline(entries: entries, policy: .after(Date().addingTimeInterval(30 * 60))))
        }
    }

    private func prayerDetails(at date: Date, defaults: UserDefaults?, arabic: Bool) -> (String, String) {
        let now = Int(date.timeIntervalSince1970 * 1000)
        let next = [0, 2, 3, 4, 5, 6].first { index in
            (defaults?.integer(forKey: "prayer_\(index)_epoch") ?? 0) > now
        }
        let hasLocation = defaults?.string(forKey: "location_en") != nil
        let prayer = next.flatMap { defaults?.string(forKey: "prayer_\($0)_\(arabic ? "ar" : "en")") }
            ?? (hasLocation
                ? (arabic ? "افتح إسلامي لتحديث المواقيت" : "Open Islamy to refresh times")
                : (arabic ? "حدّد مدينتك في إسلامي" : "Set your city in Islamy"))
        let time = next.flatMap { defaults?.string(forKey: "prayer_\($0)_time") } ?? ""
        return (prayer, time)
    }

    private func makeEntry(completion: @escaping (PrayerEntry) -> Void) {
        let defaults = UserDefaults(suiteName: appGroup)
        let arabic = usesArabic(defaults)
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        let battery = defaults?.bool(forKey: "battery") == true && level >= 0
            ? Int((level * 100).rounded()) : nil
        let istighfar = defaults?.bool(forKey: "istighfar") == true
            ? defaults?.integer(forKey: dayKey("istighfar")) : nil

        let finish: (Int?) -> Void = { steps in
            let date = Date()
            let details = self.prayerDetails(at: date, defaults: defaults, arabic: arabic)
            completion(PrayerEntry(date: date, prayer: details.0, time: details.1,
                                   battery: battery, steps: steps, istighfar: istighfar))
        }
        guard defaults?.bool(forKey: "steps") == true,
              CMPedometer.isStepCountingAvailable() else {
            finish(nil)
            return
        }
        pedometer.queryPedometerData(from: Calendar.current.startOfDay(for: Date()), to: Date()) {
            data, error in
            finish(error == nil ? data?.numberOfSteps.intValue : nil)
        }
    }
}

@available(iOS 17.0, *)
struct IncrementIstighfarIntent: AppIntent {
    static var title: LocalizedStringResource = "Add istighfar"
    static var description = IntentDescription("Increase today's istighfar count by one")

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: appGroup)
        let key = dayKey("istighfar")
        defaults?.set((defaults?.integer(forKey: key) ?? 0) + 1, forKey: key)
        WidgetCenter.shared.reloadTimelines(ofKind: "PrayerWidget")
        return .result()
    }
}

struct PrayerWidgetView: View {
    let entry: PrayerEntry
    @Environment(\.widgetFamily) private var family
    private var istighfarLabel: String { usesArabic() ? "استغفار" : "Istighfar" }
    private func batterySymbol(_ level: Int) -> String {
        switch level {
        case ..<13: return "battery.0"
        case ..<38: return "battery.25"
        case ..<63: return "battery.50"
        case ..<88: return "battery.75"
        default: return "battery.100"
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.time.isEmpty ? entry.prayer : "\(entry.prayer)  \(entry.time)")
                .font(.headline)
                .lineLimit(entry.time.isEmpty ? 2 : 1)
            HStack(spacing: 7) {
                if let battery = entry.battery {
                    Label("\(battery)%", systemImage: batterySymbol(battery))
                }
                if let steps = entry.steps {
                    Label("\(steps)", systemImage: "figure.walk")
                }
            }.font(.caption2).lineLimit(1)
            if let count = entry.istighfar {
                if #available(iOS 17.0, *) {
                    Button(intent: IncrementIstighfarIntent()) {
                        Text("\(istighfarLabel) \(count) +").font(.caption2)
                    }.buttonStyle(.plain)
                } else {
                    Text("\(istighfarLabel) \(count)").font(.caption2)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, usesArabic() ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder var body: some View {
        if family == .accessoryRectangular {
            if #available(iOS 17.0, *) {
                content
                    .foregroundColor(.primary)
                    .containerBackground(for: .widget) { Color.clear }
            } else {
                content.foregroundColor(.primary)
            }
        } else if #available(iOS 17.0, *) {
            content
                .foregroundColor(.white)
                .containerBackground(for: .widget) {
                    Color(red: 0.07, green: 0.32, blue: 0.29)
                }
        } else {
            content
                .padding(12)
                .background(Color(red: 0.07, green: 0.32, blue: 0.29))
                .foregroundColor(.white)
        }
    }
}

@main
struct PrayerWidget: Widget {
    let kind = "PrayerWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName(usesArabic() ? "مواقيت الصلاة" : "Islamy Prayer Times")
        .description(usesArabic()
            ? "الصلاة القادمة والبطارية والخطوات والاستغفار"
            : "Next prayer, battery, walking steps, and istighfar")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
