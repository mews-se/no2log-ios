import SwiftData
import SwiftUI

struct VisitEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    // nil for a new one
    let visit: Visit?
    @State private var wall: Date

    init(visit: Visit?) {
        self.visit = visit
        _wall = State(initialValue: visit?.wall ?? .wallNow)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("When", selection: $wall, in: ...max(Date.wallNow, visit?.wall ?? .distantPast))
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, .wall)
                    .environment(\.timeZone, .gmt)
                if let visit {
                    Button("Delete", role: .destructive) {
                        context.delete(visit)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle(visit == nil ? "Earlier visit" : "Edit visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
    }

    private func save() {
        if let visit {
            visit.setWall(wall)
        } else {
            context.insert(Visit(wall: wall))
        }
        try? context.save()
        dismiss()
    }
}
