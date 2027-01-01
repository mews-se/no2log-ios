import SwiftData
import SwiftUI

struct LogView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Visit.date) private var visits: [Visit]

    @State private var justLogged: Visit?
    @State private var adding = false
    @State private var taps = 0

    var body: some View {
        NavigationStack {
            // the time since the last one and the turn of the day both move on their own
            TimelineView(.everyMinute) { _ in
                let stats = Stats(visits.map(\.stamp))
                VStack(spacing: 0) {
                    Spacer()
                    logButton
                    Group {
                        if let justLogged {
                            HStack(spacing: 14) {
                                Text("Logged at \(Fmt.time(justLogged.wall))")
                                Button("Undo") { undo(justLogged) }
                                    .fontWeight(.semibold)
                            }
                        } else {
                            Text(sinceLast)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(minHeight: 30)
                    .padding(.top, 26)
                    Spacer()
                    WeekStrip(stats: stats)
                    summary(stats)
                        .padding(.top, 12)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Poop Log")
            .toolbar {
                Button("Log an earlier visit", systemImage: "clock.arrow.circlepath") { adding = true }
            }
            .sheet(isPresented: $adding) { VisitEditor(visit: nil) }
        }
        .sensoryFeedback(.success, trigger: taps)
        .task(id: justLogged) {
            guard justLogged != nil, (try? await Task.sleep(for: .seconds(8))) != nil else { return }
            withAnimation { justLogged = nil }
        }
    }

    private var logButton: some View {
        Button {
            log()
        } label: {
            Logo()
                .frame(width: 230, height: 230)
                .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                .phaseAnimator([1, 0.9, 1.06, 1], trigger: taps) { view, scale in
                    view.scaleEffect(scale)
                } animation: { _ in .spring(duration: 0.2) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Log a visit"))
    }

    private var sinceLast: String {
        guard let last = visits.last else { return "Tap to log your first one" }
        return "Last one \(Fmt.duration(Date.now.timeIntervalSince(last.date))) ago"
    }

    private func summary(_ stats: Stats) -> some View {
        HStack(spacing: 12) {
            Tile(value: "\(stats.perDay[Date.wallNow.day] ?? 0)", label: "today")
            Tile(value: "\(stats.currentStreak)", label: stats.currentStreak == 1 ? "day in a row" : "days in a row")
            Tile(value: Fmt.decimal(stats.perDayAverage), label: "per day")
        }
    }

    private func log() {
        // a double tap is one visit
        if let justLogged, Date.now.timeIntervalSince(justLogged.date) < 3 { return }
        let visit = Visit()
        context.insert(visit)
        try? context.save()
        taps += 1
        withAnimation { justLogged = visit }
    }

    private func undo(_ visit: Visit) {
        withAnimation { justLogged = nil }
        context.delete(visit)
        try? context.save()
    }
}

private struct Tile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

// the last seven days, today to the right
private struct WeekStrip: View {
    let stats: Stats

    var body: some View {
        let today = Date.wallNow.day
        HStack {
            ForEach(today - 6...today, id: \.self) { day in
                let count = stats.perDay[day] ?? 0
                VStack(spacing: 6) {
                    Text(Fmt.weekday(Date(day: day).weekday).prefix(1))
                        .font(.caption)
                        .foregroundStyle(day == today ? .primary : .secondary)
                    Text("\(count)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(count > 0 ? AnyShapeStyle(.black) : AnyShapeStyle(.tertiary))
                        .frame(width: 34, height: 34)
                        .background {
                            if count > 0 {
                                Circle().fill(LinearGradient.amber)
                            } else {
                                Circle().strokeBorder(.quaternary, lineWidth: 1.5)
                            }
                        }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(Fmt.day(Date(day: day))), \(count)"))
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }
}
