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

    func longestRun(where test: (Int) -> Bool) -> Range<Int>? {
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

    var currentStreak: Int {
        days.reversed().prefix { perDay[$0] != nil }.count
    }

    // how many days had none, one, two, and three or more
    var daySpread: [Int] {
        days.reduce(into: [0, 0, 0, 0]) { $0[min(perDay[$1] ?? 0, 3)] += 1 }
    }

    // MARK: the clock

    // from midnight
    var halfHours: [Int] {
        stamps.reduce(into: Array(repeating: 0, count: 48)) { $0[$1.wall.secondOfDay / 1800] += 1 }
    }

    // a row per weekday from monday, a column per hour
    var timetable: [[Int]] {
        stamps.reduce(into: Array(repeating: Array(repeating: 0, count: 24), count: 7)) {
            $0[$1.wall.weekday][$1.wall.secondOfDay / 3600] += 1
        }
    }

    // MARK: the first visit of the day

    // a visit before four is the end of the evening before, not the start of a day
    private var firstVisits: [Int: Int] {
        stamps.reduce(into: [:]) { first, stamp in
            let second = stamp.wall.secondOfDay
            if second >= 4 * 3600 { first[stamp.wall.day] = min(first[stamp.wall.day] ?? second, second) }
        }
    }

    var rhythm: Rhythm {
        let first = firstVisits
        return Rhythm(times: first.values.sorted(), days: days.count,
                      weekday: Self.median(first.filter { Date(day: $0.key).weekday < 5 }.map { Double($0.value) }),
                      weekend: Self.median(first.filter { Date(day: $0.key).weekday >= 5 }.map { Double($0.value) }))
    }

    struct Rhythm {
        // seconds into the day, earliest first
        let times: [Int]
        let days: Int
        let weekday: Double?
        let weekend: Double?

        // the time when this share of all days, those without a visit included, have had their first
        func time(by share: Double) -> Int? {
            let index = Int((share * Double(days)).rounded(.up)) - 1
            return times.indices.contains(index) ? times[index] : nil
        }

        // the middle half of the first visits
        var window: ClosedRange<Int>? {
            guard times.count >= 3 else { return nil }
            return times[(times.count + 3) / 4 - 1]...times[(times.count * 3 + 3) / 4 - 1]
        }

        // positive when weekends start later
        var weekendShift: Double? {
            guard let weekday, let weekend else { return nil }
            return weekend - weekday
        }
    }

    // MARK: between visits

    struct Gap {
        let seconds: TimeInterval
        // when the wait was over
        let end: Date
    }

    var gaps: [Gap] {
        zip(stamps, stamps.dropFirst()).map { Gap(seconds: $1.date.timeIntervalSince($0.date), end: $1.wall) }
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: over time

    func bars(by step: Calendar.Component, in period: DateInterval?) -> [Bar] {
        let calendar = Calendar.wall
        let span = period ?? DateInterval(start: Date(day: days.lowerBound),
                                          end: Date(day: max(days.upperBound, days.lowerBound + 1)))
        guard var start = calendar.dateInterval(of: step, for: span.start)?.start else { return [] }
        let counts = Dictionary(grouping: stamps) { calendar.dateInterval(of: step, for: $0.wall)?.start ?? $0.wall }
        var bars: [Bar] = []
        while start < span.end {
            guard let next = calendar.date(byAdding: step, value: 1, to: start) else { break }
            // only the days that count, so a month half logged is not half as high
            let logged = days.clamped(to: start.day..<next.day).count
            bars.append(Bar(start: start, count: counts[start]?.count ?? 0, days: logged))
            start = next
        }
        return bars
    }

    struct Bar: Identifiable {
        let start: Date
        let count: Int
        let days: Int
        var id: Date { start }
        var perDay: Double { days == 0 ? 0 : Double(count) / Double(days) }
    }
}

extension Date {
    // monday = 0
    var weekday: Int { (day % 7 + 7) % 7 }
}
