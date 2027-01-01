import SwiftData
import SwiftUI

struct Period: Hashable {
    let title: String
    // nil for everything there is
    let interval: DateInterval?
    // what one bar in the chart stands for
    let step: Calendar.Component

    static let all = Period(title: "All time", interval: nil, step: .month)
}

struct StatsView: View {
    @Query(sort: \Visit.date) private var visits: [Visit]

    enum Granularity: String, CaseIterable, Identifiable {
        case week = "Week", month = "Month", year = "Year", custom = "Custom"

        var id: String { rawValue }

        var component: Calendar.Component {
            switch self {
            case .week: return .weekOfYear
            case .month, .custom: return .month
            case .year: return .year
            }
        }
    }

    @State private var granularity: Granularity = .month
    @State private var from = Date(day: Date.wallNow.day - 29)
    @State private var to = Date(day: Date.wallNow.day)

    var body: some View {
        NavigationStack {
            Group {
                if visits.isEmpty {
                    ContentUnavailableView("Nothing logged yet", systemImage: "chart.bar")
                } else {
                    list
                }
            }
            .navigationTitle("Statistics")
            .navigationDestination(for: Period.self) { period in
                PeriodView(period: period, stats: Stats(visits.map(\.stamp), in: period.interval))
            }
        }
    }

    private var list: some View {
        let stamps = visits.map(\.stamp)
        return List {
            Section {
                row(.all, stamps)
            }
            Section {
                Picker("Period", selection: $granularity) {
                    ForEach(Granularity.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            if granularity == .custom {
                Section {
                    DatePicker("From", selection: $from, in: ...to, displayedComponents: .date)
                    DatePicker("To", selection: $to, in: from...Date(day: Date.wallNow.day), displayedComponents: .date)
                }
                .environment(\.calendar, .wall)
                .environment(\.timeZone, .gmt)
                Section {
                    row(custom, stamps)
                }
            } else {
                Section {
                    ForEach(periods(stamps), id: \.self) { row($0, stamps) }
                }
            }
        }
    }

    private func row(_ period: Period, _ stamps: [Stamp]) -> some View {
        let stats = Stats(stamps, in: period.interval)
        return NavigationLink(value: period) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(period.title)
                        .font(.headline)
                    Text("\(stats.activeDays) of \(Fmt.count(stats.days.count, "day", "days")), \(Fmt.decimal(stats.perDayAverage)) per day")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(stats.count)")
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
            }
        }
    }

    private var custom: Period {
        let days = from.day..<to.day + 1
        return Period(title: Fmt.days(days, year: true),
                      interval: DateInterval(start: Date(day: days.lowerBound), end: Date(day: days.upperBound)),
                      step: days.count > 62 ? .month : .day)
    }

    private func periods(_ stamps: [Stamp]) -> [Period] {
        let calendar = Calendar.wall
        let intervals = Set(stamps.compactMap { calendar.dateInterval(of: granularity.component, for: $0.wall) })
        return intervals.sorted { $0.start > $1.start }.map { interval in
            switch granularity {
            case .week:
                let week = calendar.component(.weekOfYear, from: interval.start)
                let year = calendar.component(.yearForWeekOfYear, from: interval.start)
                return Period(title: "Week \(week), \(year)", interval: interval, step: .day)
            case .month, .custom:
                return Period(title: Fmt.month(interval.start), interval: interval, step: .day)
            case .year:
                return Period(title: Fmt.year(interval.start), interval: interval, step: .month)
            }
        }
    }
}
