import SwiftUI

// numbers with no use whatsoever
extension Stats {
    private func minute(_ date: Date) -> Int { date.secondOfDay / 60 }

    var missingHours: [Int] {
        let seen = Set(stamps.map { $0.wall.secondOfDay / 3600 })
        return (0..<24).filter { !seen.contains($0) }
    }

    // the last half hour of the day is close enough to brag about
    var closestToMidnight: Date? {
        stamps.map(\.wall).filter { minute($0) >= 23 * 60 + 30 }.max { minute($0) < minute($1) }
    }

    var longestRunOfOnes: Range<Int>? { longestRun { perDay[$0] == 1 } }

    // visits at the very minute of one the day before
    var repeats: [Date] {
        let seen = Set(stamps.map { $0.wall.day * 1440 + minute($0.wall) })
        return stamps.map(\.wall).filter { seen.contains(($0.day - 1) * 1440 + minute($0)) }
    }

    // times that read the same backwards, going by the clock on this phone
    var mirrorTimes: [Date] {
        var known: [Int: Bool] = [:]
        return stamps.map(\.wall).filter { wall in
            if let answer = known[minute(wall)] { return answer }
            let digits = Fmt.time(wall).filter(\.isNumber)
            let answer = String(digits.reversed()) == digits
            known[minute(wall)] = answer
            return answer
        }
    }

    var encores: Int { gaps.filter { $0.seconds < 3600 }.count }
    var oddMinutes: Int { stamps.filter { !minute($0.wall).isMultiple(of: 2) }.count }
}

struct Fact: Identifiable {
    let symbol: String
    let title: String
    let text: String
    var id: String { symbol }

    // a full flush is six litres on nearly every toilet sold in europe (jrc, 2013) and 2.6 gallons,
    // 9.8 litres, in the average american home (residential end uses of water, 2016)
    static func water(visits: Int) -> String {
        let europe = Double(visits) * 6, us = Double(visits) * 9.8
        // 150 litres to a bathtub
        let tubs = europe >= 300
        let amounts = [europe, us].map { Int((tubs ? $0 / 150 : $0).rounded()).formatted(.number.locale(.app)) }
        return "\(amounts[0]) \(tubs ? "bathtubs" : "litres") in Europe, \(amounts[1]) in the US"
    }

    // the day is written by the caller, who knows whether it needs a year
    static func all(_ stats: Stats, day: (Date) -> String, days: (Range<Int>) -> String) -> [Fact] {
        guard stats.count > 0 else { return [] }
        var facts: [Fact] = []

        facts.append(Fact(symbol: "bathtub.fill", title: water(visits: stats.count),
                          text: "Flushing water, at six litres a time against almost ten."))

        let minutes = stats.count * 5
        facts.append(Fact(symbol: "film.fill", title: "\(Fmt.duration(TimeInterval(minutes * 60))) in the smallest room",
                          text: "If every visit takes five minutes." + (minutes < 240 ? ""
                              : " You could have seen \((minutes / 120).formatted(.number.locale(.app))) films instead.")))

        // about six minutes a visit with a phone and three without, from the middle of each answer
        // in a survey of 125 adults (plos one, 2025)
        facts.append(Fact(symbol: "iphone", title: "\(Fmt.duration(TimeInterval(stats.count * 3 * 60))) lost to the phone",
                          text: "If you bring it. A visit takes about six minutes with one, three without."))

        let missing = stats.missingHours
        if missing.isEmpty {
            facts.append(Fact(symbol: "square.grid.3x3.fill", title: "Full house",
                              text: "There is no hour of the day you have not been."))
        } else if stats.count >= 3 {
            let text = missing.count > 6 ? "\(missing.count) to go for a full house."
                : "Still missing \(missing.map(Fmt.hour).formatted(.list(type: .and).locale(.app)))."
            facts.append(Fact(symbol: "square.grid.3x3.fill", title: "\(24 - missing.count) of 24 hours ticked off", text: text))
        }

        if let late = stats.closestToMidnight {
            facts.append(Fact(symbol: "moon.stars.fill",
                              title: "\(Fmt.count(1440 - late.secondOfDay / 60, "minute", "minutes")) to midnight",
                              text: "\(Fmt.time(late)) on \(day(late)). So close to being tomorrow's problem."))
        }
        if let run = stats.longestRunOfOnes, run.count >= 3 {
            facts.append(Fact(symbol: "book.fill", title: "\(run.count) days by the book",
                              text: "Exactly one a day, \(days(run))."))
        }
        if let last = stats.repeats.last {
            facts.append(Fact(symbol: "clock.arrow.2.circlepath",
                              title: "\(Fmt.count(stats.repeats.count, "case", "cases")) of déjà vu",
                              text: "The very same minute as the day before, last at \(Fmt.time(last)) on \(day(last))."))
        }
        if let last = stats.mirrorTimes.last {
            facts.append(Fact(symbol: "arrow.left.and.right", title: Fmt.count(stats.mirrorTimes.count, "mirror time", "mirror times"),
                              text: "The clock read the same backwards, like \(Fmt.time(last))."))
        }
        if stats.encores > 0 {
            facts.append(Fact(symbol: "hands.clap.fill", title: Fmt.count(stats.encores, "encore", "encores"),
                              text: "Back again within the hour."))
        }
        if stats.count >= 10 {
            let odd = stats.oddMinutes, even = stats.count - odd
            let total = Fmt.count(stats.count, "visit", "visits")
            facts.append(Fact(symbol: "dice.fill", title: odd == even ? "A perfect tie" : odd > even ? "A bit odd" : "Even tempered",
                              text: odd == even ? "As many visits on odd minutes as on even ones."
                                  : "\(max(odd, even).formatted(.number.locale(.app))) of \(total) fell on an \(odd > even ? "odd" : "even") minute."))
        }
        return facts
    }
}

struct FactRow: View {
    let fact: Fact

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: fact.symbol)
                .font(.title3)
                .foregroundStyle(LinearGradient.amber)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(fact.title)
                    .font(.headline)
                Text(fact.text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
