import Foundation

struct Stats {
    let stamps: [Stamp]
    // the days that count: from the first entry ever, and today only once it has one
    let days: Range<Int>
    let perDay: [Int: Int]

    // all is every visit there is, oldest first
    init(_ all: [Stamp], in period: DateInterval? = nil, now: Date = .wallNow) {
        if let period {
            stamps = all.filter { $0.wall >= period.start && $0.wall < period.end }
        } else {
            stamps = all
        }
        perDay = stamps.reduce(into: [:]) { $0[$1.wall.day, default: 0] += 1 }

        let today = now.day
        let first = all.first?.wall.day ?? today
        let from = max(period?.start.day ?? first, first)
        var to = min(period?.end.day ?? today + 1, today + 1)
        if to == today + 1, perDay[today] == nil { to = today }
        days = from..<max(from, to)
    }

    var count: Int { stamps.count }
    var activeDays: Int { perDay.count }
    var perDayAverage: Double { days.isEmpty ? 0 : Double(count) / Double(days.count) }

    // MARK: runs of days

    private func longestRun(where test: (Int) -> Bool) -> Range<Int>? {
        var best = 0..<0
        var start = days.lowerBound
        for day in days {
            guard test(day) else {
                start = day + 1
                continue
            }
            if day + 1 - start > best.count { best = start..<day + 1 }
        }
        return best.isEmpty ? nil : best
    }

    var longestStreak: Range<Int>? { longestRun { perDay[$0] != nil } }
    var longestBreak: Range<Int>? { longestRun { perDay[$0] == nil } }

    var currentStreak: Int {
        days.reversed().prefix { perDay[$0] != nil }.count
    }

    var busiestDay: (day: Int, count: Int)? {
        perDay.max { ($0.value, -$0.key) < ($1.value, -$1.key) }.map { (day: $0.key, count: $0.value) }
    }

    var shortestGap: (seconds: TimeInterval, wall: Date)? {
        zip(stamps, stamps.dropFirst())
            .map { (seconds: $1.date.timeIntervalSince($0.date), wall: $1.wall) }
            .min { $0.seconds < $1.seconds }
    }

    // MARK: time of day

    var hours: [Int] {
        stamps.reduce(into: Array(repeating: 0, count: 24)) { $0[$1.wall.secondOfDay / 3600] += 1 }
    }

    // monday first
    var weekdays: [Int] {
        stamps.reduce(into: Array(repeating: 0, count: 7)) { $0[$1.wall.weekday] += 1 }
    }

    // the night belongs to the evening before, so the clock turns at four
    private static func sinceFour(_ stamp: Stamp) -> Int { (stamp.wall.secondOfDay + 20 * 3600) % 86400 }

    var earliest: Date? { stamps.min { Self.sinceFour($0) < Self.sinceFour($1) }?.wall }
    var latest: Date? { stamps.max { Self.sinceFour($0) < Self.sinceFour($1) }?.wall }

    // needs three of a kind before it says anything
    var commonMinute: (wall: Date, count: Int)? {
        let minutes = stamps.reduce(into: [Int: Int]()) { $0[$1.wall.secondOfDay / 60, default: 0] += 1 }
        guard let top = minutes.max(by: { ($0.value, -$0.key) < ($1.value, -$1.key) }), top.value >= 3 else { return nil }
        return (Date(day: 0).addingTimeInterval(TimeInterval(top.key) * 60), top.value)
    }

    var nightCount: Int { hours[0..<5].reduce(0, +) }

    var workCount: Int {
        stamps.filter { $0.wall.weekday < 5 && (9..<17).contains($0.wall.secondOfDay / 3600) }.count
    }

    var weekendCount: Int { weekdays[5...].reduce(0, +) }

    // MARK: over time

    func bars(by step: Calendar.Component, in period: DateInterval?) -> [Bar] {
        let calendar = Calendar.wall
        let span = period ?? DateInterval(start: Date(day: days.lowerBound),
                                          end: Date(day: max(days.upperBound, days.lowerBound + 1)))
        guard var start = calendar.dateInterval(of: step, for: span.start)?.start else { return [] }
        let counts = Dictionary(grouping: stamps) { calendar.dateInterval(of: step, for: $0.wall)?.start ?? $0.wall }
        var bars: [Bar] = []
        while start < span.end {
            bars.append(Bar(start: start, count: counts[start]?.count ?? 0))
            guard let next = calendar.date(byAdding: step, value: 1, to: start) else { break }
            start = next
        }
        return bars
    }

    struct Bar: Identifiable {
        let start: Date
        let count: Int
        var id: Date { start }
    }

    // MARK: dates to remember

    var fullMoonCount: Int {
        Moon.fullMoonDays(in: days).reduce(0) { $0 + (perDay[$1] ?? 0) }
    }

    var occasions: [(name: String, count: Int)] {
        Occasion.allCases.compactMap { occasion in
            let count = perDay.filter { occasion.falls(on: $0.key) }.reduce(0) { $0 + $1.value }
            return count > 0 ? (occasion.rawValue, count) : nil
        }
    }
}

enum Occasion: String, CaseIterable {
    case newYearsDay = "New Year's Day"
    case valentines = "Valentine's Day"
    case aprilFools = "April Fools' Day"
    case midsummer = "Midsummer Eve"
    case halloween = "Halloween"
    case christmasEve = "Christmas Eve"
    case christmasDay = "Christmas Day"
    case newYearsEve = "New Year's Eve"
    case friday13 = "Friday the 13th"

    func falls(on day: Int) -> Bool {
        let date = Date(day: day)
        let parts = Calendar.wall.dateComponents([.month, .day], from: date)
        let monthDay = (parts.month ?? 0, parts.day ?? 0)
        switch self {
        case .newYearsDay: return monthDay == (1, 1)
        case .valentines: return monthDay == (2, 14)
        case .aprilFools: return monthDay == (4, 1)
        case .midsummer: return monthDay.0 == 6 && (19...25).contains(monthDay.1) && date.weekday == 4
        case .halloween: return monthDay == (10, 31)
        case .christmasEve: return monthDay == (12, 24)
        case .christmasDay: return monthDay == (12, 25)
        case .newYearsEve: return monthDay == (12, 31)
        case .friday13: return monthDay.1 == 13 && date.weekday == 4
        }
    }
}

extension Date {
    // monday = 0
    var weekday: Int { (day % 7 + 7) % 7 }
}
