import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Visit.date) private var visits: [Visit]

    @AppStorage("uselessFacts") private var uselessFacts = true
    @State private var importing = false
    @State private var importResult: String?
    @State private var confirmingDelete = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Useless facts", isOn: $uselessFacts)
                } header: {
                    Text("Statistics")
                } footer: {
                    Text("The less serious part at the bottom of every period.")
                }

                Section {
                    ShareLink(item: BackupFile(text: Backup.write(visits)),
                              preview: SharePreview("No2 Log, \(Fmt.count(visits.count, "visit", "visits"))")) {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    .disabled(visits.isEmpty)
                    Button("Import", systemImage: "square.and.arrow.down") { importing = true }
                    if let importResult {
                        Text(importResult)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("A text file with one time per line. Importing adds what is missing and leaves the rest alone.")
                }

                Section {
                    Button("Delete everything", role: .destructive) { confirmingDelete = true }
                        .disabled(visits.isEmpty)
                        .confirmationDialog("Delete \(Fmt.count(visits.count, "visit", "visits"))?",
                                            isPresented: $confirmingDelete, titleVisibility: .visible) {
                            Button("Delete everything", role: .destructive) {
                                visits.forEach(context.delete)
                                try? context.save()
                            }
                        } message: {
                            Text("This cannot be undone. Export a backup first if you want to keep them.")
                        }
                }

                Section {
                    VStack(spacing: 4) {
                        Logo()
                            .frame(width: 72, height: 72)
                            .padding(.bottom, 6)
                        Text("No2 Log")
                            .font(.title3.weight(.semibold))
                        Text(version)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text("No account, no ads, nothing to buy. The log stays on this phone.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Settings")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
                importResult = load(result)
            }
        }
    }

    private func load(_ result: Result<URL, Error>) -> String {
        do {
            let url = try result.get()
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let (read, unreadable) = Backup.read(try String(contentsOf: url, encoding: .utf8))

            var known = Set(visits.map(\.date))
            let new = read.filter { $0.date <= .now && known.insert($0.date).inserted }
            new.forEach(context.insert)
            try context.save()

            var parts = ["\(new.count) added", "\(read.count - new.count) skipped"]
            if unreadable > 0 { parts.append("\(Fmt.count(unreadable, "line", "lines")) not understood") }
            return parts.joined(separator: ", ")
        } catch {
            return error.localizedDescription
        }
    }
}
