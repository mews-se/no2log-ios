import SwiftData
import SwiftUI

struct TimelineTab: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]

    @State private var editing: Visit?
    @State private var adding = false

    private var months: [(start: Date, visits: [Visit])] {
        Dictionary(grouping: visits) { Calendar.wall.dateInterval(of: .month, for: $0.wall)?.start ?? $0.wall }
            .map { (start: $0.key, visits: $0.value) }
            .sorted { $0.start > $1.start }
    }

    var body: some View {
        NavigationStack {
            Group {
                if visits.isEmpty {
                    ContentUnavailableView("Nothing logged yet", systemImage: "calendar.day.timeline.left")
                } else {
                    List {
                        ForEach(months, id: \.start) { month in
                            Section {
                                ForEach(month.visits) { row($0) }
                                    .onDelete { offsets in
                                        offsets.map { month.visits[$0] }.forEach(context.delete)
                                        try? context.save()
                                    }
                            } header: {
                                HStack {
                                    Text(Fmt.month(month.start))
                                    Spacer()
                                    Text("\(month.visits.count)")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Timeline")
            .toolbar {
                Button("Log an earlier visit", systemImage: "plus") { adding = true }
            }
            .sheet(item: $editing) { VisitEditor(visit: $0) }
            .sheet(isPresented: $adding) { VisitEditor(visit: nil) }
        }
    }

    private func row(_ visit: Visit) -> some View {
        Button { editing = visit } label: {
            HStack {
                Text(Fmt.day(visit.wall))
                Spacer()
                Text(Fmt.time(visit.wall))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
