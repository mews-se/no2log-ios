import SwiftData
import SwiftUI

struct Period: Hashable {
    let title: String
    // nil for everything there is
    let interval: DateInterval?
    // what one bar in the chart stands for
    let step: Calendar.Component
    // the week, month or year this is, if it is one
    var unit: Calendar.Component?

    static let all = Period(title: "All time", interval: nil, step: .month)

    init(title: String, interval: DateInterval?, step: Calendar.Component) {
        self.title = title
        self.interval = interval
        self.step = step
    }

    init(_ unit: Calendar.Component, _ interval: DateInterval) {
        switch unit {
        case .weekOfYear:
            let week = Calendar.wall.component(.weekOfYear, from: interval.start)
            title = "Week \(week), \(Calendar.wall.component(.yearForWeekOfYear, from: interval.start))"
        case .year:
            title = Fmt.year(interval.start)
        default:
            title = Fmt.month(interval.start)
        }
        self.interval = interval
        self.unit = unit
        step = unit == .year ? .month : .day
    }

    var previous: Period? {
        guard let unit, let interval,
              let before = Calendar.wall.date(byAdding: unit, value: -1, to: interval.start) else { return nil }
        return Period(unit, DateInterval(start: before, end: interval.start))
    }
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
                PeriodView(period: period, stamps: visits.map(\.stamp))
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
        return intervals.sorted { $0.start > $1.start }.map { Period(granularity.component, $0) }
    }
}
