import Foundation

// the app speaks english only. the region still owns numbers, dates and the clock
extension Locale {
    static let app: Locale = {
        guard let region = Locale.current.region?.identifier else { return Locale(identifier: "en") }
        return Locale(identifier: "en_\(region)")
    }()
}

// every date in here is a wall time
enum Fmt {
    private static let base = Date.FormatStyle(locale: .app, calendar: .wall, timeZone: .gmt)

    static func time(_ date: Date) -> String {
        date.formatted(base.hour().minute())
    }

    static func day(_ date: Date) -> String {
        date.formatted(base.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func shortDay(_ date: Date) -> String {
        date.formatted(base.day().month(.abbreviated))
    }

    static func fullDay(_ date: Date) -> String {
        date.formatted(base.day().month(.abbreviated).year())
    }

    static func month(_ date: Date) -> String {
        date.formatted(base.month(.wide).year())
    }

    static func monthName(_ date: Date) -> String {
        date.formatted(base.month(.wide))
    }

    static func shortMonth(_ date: Date) -> String {
        date.formatted(base.month(.abbreviated))
    }

    static func year(_ date: Date) -> String {
        date.formatted(base.year())
    }

    static func hour(_ hour: Int) -> String {
        Date(day: 0).addingTimeInterval(TimeInterval(hour) * 3600).formatted(base.hour())
    }

    static func hourSpan(_ hour: Int) -> String {
        let start = Date(day: 0).addingTimeInterval(TimeInterval(hour) * 3600)
        let style = Date.IntervalFormatStyle(locale: .app, calendar: .wall, timeZone: .gmt).hour()
        return (start..<start.addingTimeInterval(3600)).formatted(style)
    }

    static func weekday(_ weekday: Int) -> String {
        Date(day: weekday).formatted(base.weekday(.wide))
    }

    static func days(_ days: Range<Int>, year: Bool) -> String {
        let format = year ? fullDay : shortDay
        let first = Date(day: days.lowerBound), last = Date(day: days.upperBound - 1)
        return days.count == 1 ? format(first) : "\(format(first)) – \(format(last))"
    }

    static func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(.app))
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)).locale(.app))
    }

    static func duration(_ seconds: TimeInterval) -> String {
        guard seconds >= 60 else { return "under a minute" }
        return Duration.seconds(seconds).formatted(
            .units(allowed: [.days, .hours, .minutes], width: .abbreviated, maximumUnitCount: 2).locale(.app))
    }

    static func count(_ n: Int, _ one: String, _ many: String) -> String {
        "\(n.formatted(.number.locale(.app))) \(n == 1 ? one : many)"
    }
}
