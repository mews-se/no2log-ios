import SwiftUI

struct AboutView: View {
    private static let site = "https://no2log.martinstockzell.se/"

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return "\(short) (\(build))"
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 4) {
                    Logo()
                        .frame(width: 72, height: 72)
                        .padding(.bottom, 6)
                        .accessibilityHidden(true)
                    Text("No2 Log")
                        .font(.title2.weight(.semibold))
                    Text(version)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("A project by Martin Stockzell (mews-se)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
            }

            Section {
                HStack(spacing: 13) {
                    Image(systemName: "heart.fill")
                        .font(.title3)
                        .foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Free and open source")
                            .font(.subheadline.weight(.semibold))
                        Text("No ads, no tracking, nothing to buy")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 3)
                .accessibilityElement(children: .combine)

                LinkRow(icon: "chevron.left.forwardslash.chevron.right", title: "Source code", detail: "GitHub",
                        url: "https://github.com/mews-se/no2log-ios")
                LabeledContent {
                    Text("MIT")
                } label: {
                    Label("License", systemImage: "doc.plaintext")
                }
                LinkRow(icon: "gift", title: "Donate", detail: "If you feel like giving back",
                        url: Self.site + "donate/")
            } header: {
                Text("Open source")
            } footer: {
                Text("The code is there to read, build and change.")
            }

            Section {
                LinkRow(icon: "questionmark.circle", title: "Support",
                        detail: "Common questions, and the sources of the useless facts", url: Self.site + "support/")
                LinkRow(icon: "hand.raised", title: "Privacy Policy", detail: "The log stays on this phone",
                        url: Self.site + "privacy/")
            } header: {
                Text("Help")
            } footer: {
                Text("No2 Log keeps count. It makes no diagnosis and gives no advice, so ask a doctor about symptoms.")
            }
        }
        // the list's default first-section margin leaves a hole between the bar and the logo
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationTitle("About No2 Log")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LinkRow: View {
    let icon: String
    let title: String
    let detail: String
    let url: String

    var body: some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(.tint)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(Color.primary)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Color.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
