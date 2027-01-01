import Charts
import SwiftUI

struct PeriodView: View {
    @AppStorage("uselessFacts") private var uselessFacts = true
    let period: Period
    private let stats: Stats
    private let previous: Stats?
    // what one bar in the trend stands for, and the span it covers
    private let step: Calendar.Component
    private let span: DateInterval?

    // days or visits before a section has anything to say
    private static let enough = 3

    init(period: Period, stamps: [Stamp]) {
        self.period = period
        stats = Stats(stamps, in: period.interval)
        // per day, so a period still running compares fairly with the one before
        previous = period.previous.map { Stats(stamps, in: $0.interval) }.flatMap { $0.days.count >= 7 ? $0 : nil }
        // a young log would be a bar or two by the month, so it goes by the day until it covers three of them
        let young = period.step == .month && stats.days.count <= 62
        step = young ? .day : period.step
        span = young ? nil : period.interval
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 28) {
                if stats.count == 0 {
                    ContentUnavailableView("Nothing logged in this period", systemImage: "circle.dashed")
                } else {
                    VStack(spacing: 10) {
                        Dial(halfHours: stats.halfHours, count: stats.count)
                            .frame(maxWidth: 330)
                        Text("Each line is half an hour. The longer it is, the more visits.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    figures
                    rhythm
                    timetable
                    between
                    days
                    trend
                    if uselessFacts { facts }
                    upcoming
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .navigationTitle(period.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    // a day needs its year once the period holds more than one of them
    private var severalYears: Bool {
        guard let first = stats.stamps.first, let last = stats.stamps.last else { return false }
        return Fmt.year(first.wall) != Fmt.year(last.wall)
    }

    private func day(_ date: Date) -> String {
        severalYears ? Fmt.fullDay(date) : Fmt.shortDay(date)
    }

    private var unitName: String {
        switch period.unit {
        case .weekOfYear: "week"
        case .month: "month"
        default: "year"
        }
    }

    private var figures: some View {
        HStack(alignment: .top) {
            Figure(value: Fmt.decimal(stats.perDayAverage), label: "per day",
                   note: previous.map { "\(Fmt.decimal($0.perDayAverage)) the \(unitName) before" })
            Figure(value: "\(stats.activeDays)", label: "of \(Fmt.count(stats.days.count, "day", "days"))")
            if let streak = stats.longestStreak {
                Figure(value: "\(streak.count)", label: streak.count == 1 ? "day in a row" : "days in a row",
                       note: Fmt.days(streak, year: severalYears))
            }
        }
    }

    // MARK: the first visit of the day

    @ViewBuilder
    private var rhythm: some View {
        let rhythm = stats.rhythm
        if rhythm.times.count >= Self.enough, let window = rhythm.window {
            let half = rhythm.time(by: 0.5)
            Block(title: "First of the day",
                  text: half.map { "By \(Fmt.clock($0)), half of your days have had their first visit." }
                    ?? "Fewer than half of your days have a visit after four in the morning.") {
                Chart {
                    ForEach(curve(rhythm), id: \.hour) { point in
                        AreaMark(x: .value("Time", point.hour), y: .value("Share of days", point.share))
                            .foregroundStyle(LinearGradient(colors: [.accentColor.opacity(0.45), .accentColor.opacity(0.05)],
                                                            startPoint: .top, endPoint: .bottom))
                        LineMark(x: .value("Time", point.hour), y: .value("Share of days", point.share))
                            .foregroundStyle(Color.accentColor)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                    }
                    if let half {
                        PointMark(x: .value("Time", Double(half) / 3600), y: .value("Share of days", 0.5))
                            .foregroundStyle(Color.primary)
                            .symbolSize(70)
                    }
                }
                .chartXScale(domain: 4...24)
                .chartYScale(domain: 0...1)
                .chartXAxis {
                    AxisMarks(values: [6, 12, 18]) { value in
                        AxisGridLine()
                        AxisValueLabel { if let hour = value.as(Int.self) { Text(Fmt.hour(hour)) } }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: [0, 0.5, 1]) { value in
                        AxisGridLine()
                        AxisValueLabel { if let share = value.as(Double.self) { Text(Fmt.percent(share)) } }
                    }
                }
                .frame(height: 150)
                Row("Usual window", "\(Fmt.clock(window.lowerBound)) – \(Fmt.clock(window.upperBound))")
                if let shift = rhythm.weekendShift, rhythm.times.count >= 7 {
                    Row("Weekends", abs(shift) < 300 ? "same as weekdays"
                        : "\(Fmt.duration(abs(shift))) \(shift > 0 ? "later" : "earlier")")
                }
            }
        }
    }

    // a step at every quarter of an hour is as fine as the chart can show
    private func curve(_ rhythm: Stats.Rhythm) -> [(hour: Double, share: Double)] {
        stride(from: 4.0, through: 24.0, by: 0.25).map { hour in
            let reached = rhythm.times.prefix { Double($0) <= hour * 3600 }.count
            return (hour, Double(reached) / Double(max(rhythm.days, 1)))
        }
    }

    // MARK: the week

    @ViewBuilder
    private var timetable: some View {
        let rows = stats.timetable
        let slots = rows.indices.flatMap { weekday in
            rows[weekday].indices.map { (weekday: weekday, hour: $0, count: rows[weekday][$0]) }
        }
        if stats.count >= Self.enough, let top = slots.max(by: { $0.count < $1.count }) {
            let alone = slots.filter { $0.count == top.count }.count == 1
            Block(title: "Timetable",
                  text: !alone ? "A dot for every hour of the week, bigger with more visits."
                    : "\(Fmt.weekday(top.weekday)) between \(Fmt.clock(top.hour * 3600)) and \(Fmt.clock((top.hour + 1) % 24 * 3600)) is the busiest hour of the week.") {
                Timetable(rows: rows)
            }
        }
    }

    // MARK: between visits

    @ViewBuilder
    private var between: some View {
        let gaps = stats.gaps
        if stats.count >= Self.enough, let typical = Stats.median(gaps.map(\.seconds)),
           let longest = gaps.max(by: { $0.seconds < $1.seconds }),
           let shortest = gaps.min(by: { $0.seconds < $1.seconds }) {
            let bins = Waits(gaps.map { $0.seconds / 3600 })
            Block(title: "Between visits", text: "The typical wait is \(Fmt.duration(typical)).") {
                Chart(bins.counts.indices, id: \.self) { index in
                    RectangleMark(xStart: .value("From", Double(index * bins.width) + Double(bins.width) * 0.06),
                                  xEnd: .value("To", Double((index + 1) * bins.width) - Double(bins.width) * 0.06),
                                  yStart: .value("None", 0), yEnd: .value("Waits", bins.counts[index]))
                        .foregroundStyle(LinearGradient.amber)
                        .cornerRadius(3)
                }
                .chartXScale(domain: 0...bins.counts.count * bins.width)
                .chartXAxis {
                    AxisMarks(values: bins.ticks) { value in
                        AxisValueLabel { if let hours = value.as(Int.self) { Text(bins.name(hours)) } }
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 110)
                Row("Longest", "\(Fmt.duration(longest.seconds)), over on \(day(longest.end))")
                Row("Shortest", "\(Fmt.duration(shortest.seconds)), \(day(shortest.end))")
            }
        }
    }

    // MARK: days and trend

    @ViewBuilder
    private var days: some View {
        let spread = stats.daySpread
        let names = ["None", "One", "Two", "Three or more"]
        if stats.days.count >= Self.enough, let top = spread.indices.max(by: { spread[$0] < spread[$1] }) {
            let alone = spread.filter { $0 == spread[top] }.count == 1
            Block(title: "Days by count",
                  text: !alone ? "How many visits your days had." : ["Days without a visit are the most common.", "One a day is the most common.",
                         "Two a day is the most common.", "Three or more a day is the most common."][top]) {
                GeometryReader { proxy in
                    let used = spread.filter { $0 > 0 }.count
                    let width = proxy.size.width - CGFloat(used - 1) * 3
                    HStack(spacing: 3) {
                        ForEach(spread.indices.filter { spread[$0] > 0 }, id: \.self) { index in
                            shade(index)
                                .frame(width: width * CGFloat(spread[index]) / CGFloat(stats.days.count))
                        }
                    }
                }
                .frame(height: 26)
                .clipShape(.rect(cornerRadius: 8))
                ForEach(spread.indices, id: \.self) { index in
                    HStack {
                        shade(index)
                            .frame(width: 12, height: 12)
                            .clipShape(.rect(cornerRadius: 3))
                        Row(names[index], Fmt.count(spread[index], "day", "days"))
                    }
                }
            }
        }
    }

    private func shade(_ index: Int) -> Color {
        index == 0 ? Color.secondary.opacity(0.3) : Color.accentColor.opacity([0.4, 0.7, 1][index - 1])
    }

    @ViewBuilder
    private var trend: some View {
        let bars = stats.bars(by: step, in: span)
        let monthly = step == .month
        if bars.filter({ $0.days > 0 }).count >= Self.enough {
            Block(title: "Trend", text: monthly ? "Visits per day, month for month. The line is the average."
                    : "Visits day for day. The line is the average.") {
                Chart {
                    ForEach(bars) { bar in
                        BarMark(x: .value("When", bar.start, unit: step, calendar: .wall),
                                y: .value("Visits", monthly ? bar.perDay : Double(bar.count)))
                            .foregroundStyle(LinearGradient.amber)
                            .cornerRadius(3)
                    }
                    RuleMark(y: .value("Average", stats.perDayAverage))
                        .foregroundStyle(Color.primary)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                }
                .chartXAxis {
                    AxisMarks(values: axisDates(bars)) { value in
                        AxisValueLabel(centered: bars.count <= 7) {
                            if let date = value.as(Date.self), date <= bars[bars.count - 1].start {
                                Text(axisLabel(date, of: bars.count))
                            }
                        }
                    }
                }
                .chartYScale(domain: 0...max(bars.map { monthly ? $0.perDay : Double($0.count) }.max() ?? 1, 1) * 1.1)
                .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
                .environment(\.calendar, .wall)
                .environment(\.timeZone, .gmt)
                .frame(height: 130)
            }
        }
    }

    private var facts: some View {
        Block(title: "Useless facts", text: "Nobody asked, but here they are.") {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Fact.all(stats, day: day, days: { Fmt.days($0, year: severalYears) })) { FactRow(fact: $0) }
            }
            .padding(.top, 4)
        }
    }

    // what a period still running has too little for. a finished one never gets it, so says nothing
    @ViewBuilder
    private var upcoming: some View {
        let running = period.interval.map { $0.start <= .wallNow && .wallNow < $0.end } ?? true
        let missing = [("First of the day", stats.rhythm.times.count, "days"), ("Timetable", stats.count, "visits"),
                       ("Between visits", stats.count, "visits"), ("Days by count", stats.days.count, "days"),
                       ("Trend", stats.days.count, "days")].filter { $0.1 < Self.enough }
        if running, !missing.isEmpty {
            Block(title: "Still to come", text: "These need a few days to go by.") {
                ForEach(missing, id: \.0) { title, have, unit in
                    Row(title, "\(have) of \(Self.enough) \(unit)")
                }
            }
        }
    }

    private func axisDates(_ bars: [Stats.Bar]) -> [Date] {
        // a few bars get a label each, centred between one tick and the next, so the last needs one after it
        if bars.count <= 7, let last = bars.last,
           let end = Calendar.wall.date(byAdding: step, value: 1, to: last.start) {
            return bars.map(\.start) + [end]
        }
        let stride = max(bars.count / 4, 1)
        return bars.indices.filter { $0 % stride == 0 }.map { bars[$0].start }
    }

    private func axisLabel(_ date: Date, of count: Int) -> String {
        if step == .month { return Fmt.shortMonth(date) }
        return count <= 7 ? String(Fmt.weekday(date.weekday).prefix(3)) : Fmt.shortDay(date)
    }
}

// waits in hours, in at most sixteen bins. the last one takes the stragglers
private struct Waits {
    let width: Int
    let counts: [Int]
    // whether the last bin holds waits longer than its own width
    private let open: Bool

    init(_ hours: [Double]) {
        let sorted = hours.sorted()
        let reach = max(sorted[(sorted.count * 98 + 99) / 100 - 1], 1)
        let width = [1, 2, 3, 4, 6, 12, 24, 48].first { reach / Double($0) < 16 } ?? 96
        let last = Int(reach) / width
        counts = sorted.reduce(into: Array(repeating: 0, count: last + 1)) { $0[min(Int($1) / width, last)] += 1 }
        self.width = width
        open = sorted.last! >= Double((last + 1) * width)
    }

    private var last: Int { (counts.count - 1) * width }

    var ticks: [Int] {
        let step = width * max(counts.count / 4, 1)
        return stride(from: 0, to: last - step / 2, by: step) + [last]
    }

    func name(_ hours: Int) -> String {
        hours == last && open ? "\(hours)+" : "\(hours) h"
    }
}

private struct Figure: View {
    let value: String
    let label: String
    var note: String?

    var body: some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.footnote)
            if let note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct Block<Content: View>: View {
    let title: String
    let text: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            content
        }
    }
}

private struct Row: View {
    let label: String
    let value: String

    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}
