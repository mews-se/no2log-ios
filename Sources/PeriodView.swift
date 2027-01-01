import Charts
import SwiftUI

struct PeriodView: View {
    let period: Period
    let stats: Stats

    // a day needs its year once the period holds more than one of them
    private var severalYears: Bool {
        guard let first = stats.stamps.first, let last = stats.stamps.last else { return false }
        return Fmt.year(first.wall) != Fmt.year(last.wall)
    }

    private func day(_ date: Date) -> String {
        severalYears ? Fmt.fullDay(date) : Fmt.shortDay(date)
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                if stats.count == 0 {
                    ContentUnavailableView("Nothing logged in this period", systemImage: "chart.bar")
                } else {
                    total
                    overTime
                    streak
                    timeOfDay
                    work
                    calendarDates
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(period.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var total: some View {
        Card(icon: "sum", caption: "In total", value: stats.count.formatted(.number.locale(.app)),
             text: stats.count == 1 ? "poop logged" : "poops logged") {
            Facts {
                Fact("Days with a visit", "\(stats.activeDays) of \(stats.days.count)")
                Fact("Per day", Fmt.decimal(stats.perDayAverage))
            }
        }
    }

    @ViewBuilder
    private var overTime: some View {
        let bars = stats.bars(by: period.step, in: period.interval)
        if bars.count > 1, let peak = bars.max(by: { $0.count < $1.count }) {
            let monthly = period.step == .month
            let tied = bars.filter { $0.count == peak.count }.count > 1
            Card(icon: "chart.bar.fill", caption: monthly ? "Per month" : "Per day",
                 value: tied ? "\(peak.count)" : monthly ? monthTitle(peak.start) : Fmt.day(peak.start),
                 text: tied ? "at most in a \(monthly ? "month" : "day")" : "was the peak, with \(peak.count)") {
                Chart(bars) { bar in
                    BarMark(x: .value("When", bar.start, unit: period.step, calendar: .wall),
                            y: .value("Visits", bar.count))
                        .foregroundStyle(bar.count == peak.count ? Color.accentColor : Color.secondary.opacity(0.45))
                        .cornerRadius(3)
                }
                .chartXAxis {
                    AxisMarks(values: axisDates(bars)) { value in
                        AxisValueLabel(centered: bars.count <= 12) {
                            if let date = value.as(Date.self) { Text(axisLabel(date, of: bars.count)) }
                        }
                    }
                }
                .chartYScale(domain: 0...peak.count)
                .chartYAxis { AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) }
                .environment(\.calendar, .wall)
                .environment(\.timeZone, .gmt)
                .frame(height: 150)
            }
        }
    }

    private func monthTitle(_ date: Date) -> String {
        severalYears ? Fmt.month(date) : Fmt.monthName(date)
    }

    private func axisDates(_ bars: [Stats.Bar]) -> [Date] {
        let stride = bars.count <= 12 ? 1 : max(bars.count / 5, 1)
        return bars.indices.filter { $0 % stride == 0 }.map { bars[$0].start }
    }

    private func axisLabel(_ date: Date, of count: Int) -> String {
        if period.step == .month {
            return count <= 12 ? String(Fmt.monthName(date).prefix(1)) : Fmt.shortMonth(date)
        }
        return count <= 7 ? String(Fmt.weekday(date.weekday).prefix(3)) : Fmt.shortDay(date)
    }

    @ViewBuilder
    private var streak: some View {
        if let streak = stats.longestStreak {
            Card(icon: "flame.fill", caption: "Longest streak", value: "\(streak.count)",
                 text: streak.count == 1 ? "day in a row" : "days in a row") {
                if (63...371).contains(stats.days.count) {
                    HeatMap(stats: stats)
                }
                Facts {
                    Fact("The streak", Fmt.days(streak, year: severalYears))
                    if let gap = stats.longestBreak {
                        Fact("Longest break", "\(Fmt.count(gap.count, "day", "days")), \(Fmt.days(gap, year: severalYears))")
                    }
                    if let busiest = stats.busiestDay, busiest.count > 1 {
                        Fact("Busiest day", "\(day(Date(day: busiest.day))), \(busiest.count)")
                    }
                    if let gap = stats.shortestGap {
                        Fact("Quickest return", "\(Fmt.duration(gap.seconds)), \(day(gap.wall))")
                    }
                }
            }
        }
    }

    private var timeOfDay: some View {
        let hours = stats.hours
        let peak = hours.indices.max { hours[$0] < hours[$1] } ?? 0
        let weekdays = stats.weekdays
        let weekday = weekdays.indices.max { weekdays[$0] < weekdays[$1] } ?? 0
        return Card(icon: "clock.fill", caption: "Time of day", value: Fmt.hourSpan(peak), text: character(peak)) {
            Chart(hours.indices, id: \.self) { hour in
                RectangleMark(xStart: .value("From", Double(hour) + 0.1), xEnd: .value("To", Double(hour) + 0.9),
                              yStart: .value("None", 0), yEnd: .value("Visits", hours[hour]))
                    .foregroundStyle(hour == peak ? Color.accentColor : Color.secondary.opacity(0.45))
                    .cornerRadius(3)
            }
            .chartXScale(domain: 0...24)
            .chartXAxis {
                AxisMarks(values: [0, 6, 12, 18]) { value in
                    AxisValueLabel(anchor: .topLeading) {
                        if let hour = value.as(Int.self) { Text(Fmt.hour(hour)) }
                    }
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 130)
            Facts {
                Fact("Busiest weekday", Fmt.weekday(weekday))
                if let earliest = stats.earliest {
                    Fact("Earliest", "\(Fmt.time(earliest)), \(day(earliest))")
                }
                if let latest = stats.latest {
                    Fact("Latest", "\(Fmt.time(latest)), \(day(latest))")
                }
                if let common = stats.commonMinute {
                    Fact("On the dot", "\(Fmt.time(common.wall)), \(common.count) times")
                }
                Fact("In the small hours", "\(stats.nightCount)")
            }
        }
    }

    private func character(_ hour: Int) -> String {
        switch hour {
        case 5..<9: return "is rush hour. First things first."
        case 9..<12: return "is rush hour. Coffee does its job."
        case 12..<17: return "is rush hour. Lunch has somewhere to be."
        case 17..<22: return "is rush hour. Nowhere like home."
        default: return "is rush hour. No queue at this time."
        }
    }

    private var work: some View {
        Card(icon: "briefcase.fill", caption: "Office hours", value: "\(stats.workCount)",
             text: "on weekdays between nine and five") {
            Facts {
                Fact("Share of the total", Fmt.percent(Double(stats.workCount) / Double(stats.count)))
                Fact("Share on weekends", Fmt.percent(Double(stats.weekendCount) / Double(stats.count)))
            }
        }
    }

    @ViewBuilder
    private var calendarDates: some View {
        let moons = stats.fullMoonCount
        let occasions = stats.occasions
        if moons > 0 || !occasions.isEmpty {
            Card(icon: "moon.fill", caption: "Special days", value: "\(moons)", text: "under a full moon") {
                if !occasions.isEmpty {
                    Facts {
                        ForEach(occasions, id: \.name) { Fact($0.name, "\($0.count)") }
                    }
                }
            }
        }
    }
}

private struct Card<Content: View>: View {
    let icon: String
    let caption: String
    let value: String
    let text: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Label(caption, systemImage: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tint)
                Text(value)
                    .font(.system(size: 54, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(text)
                    .font(.headline)
            }
            .accessibilityElement(children: .combine)
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }
}

private struct Facts<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 10) { content }
    }
}

private struct Fact: View {
    let label: String
    let value: String

    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }

    var body: some View {
        VStack(spacing: 10) {
            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.trailing)
            }
            .font(.subheadline)
        }
        .accessibilityElement(children: .combine)
    }
}

// a column per week, a row per weekday
private struct HeatMap: View {
    let stats: Stats

    var body: some View {
        let lead = (Date(day: stats.days.lowerBound).weekday - (Calendar.wall.firstWeekday + 5) % 7 + 7) % 7
        let columns = (lead + stats.days.count + 6) / 7
        let top = max(stats.busiestDay?.count ?? 1, 2)
        Canvas { context, size in
            let pitch = size.width / CGFloat(columns)
            for (index, day) in stats.days.enumerated() {
                let cell = CGRect(x: CGFloat((lead + index) / 7) * pitch, y: CGFloat((lead + index) % 7) * pitch,
                                  width: pitch - 1.2, height: pitch - 1.2)
                let count = stats.perDay[day] ?? 0
                let strength = 0.35 + 0.65 * Double(count - 1) / Double(top - 1)
                context.fill(Path(roundedRect: cell, cornerRadius: pitch * 0.2),
                             with: count == 0 ? .color(.secondary.opacity(0.18)) : .color(.accentColor.opacity(strength)))
            }
        }
        .aspectRatio(CGFloat(columns) / 7, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
