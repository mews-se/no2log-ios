import CoreTransferable
import Foundation
import UniformTypeIdentifiers

// one visit per line, as 2026-06-23T07:31:05+02:00
enum Backup {
    private static let header = "time"

    static func write(_ visits: [Visit]) -> String {
        let formatter = ISO8601DateFormatter()
        let lines = visits.map { visit in
            formatter.timeZone = TimeZone(secondsFromGMT: visit.utcOffset) ?? .gmt
            return formatter.string(from: visit.date)
        }
        return ([header] + lines).joined(separator: "\n") + "\n"
    }

    // lines that are not a time are counted, not guessed at
    static func read(_ text: String) -> (visits: [Visit], unreadable: Int) {
        let formatter = ISO8601DateFormatter()
        var visits: [Visit] = [], unreadable = 0
        for line in text.split(whereSeparator: \.isNewline).map({ $0.trimmingCharacters(in: .whitespaces) })
        where !line.isEmpty && line != header {
            if let date = formatter.date(from: line), let offset = offset(of: line) {
                visits.append(Visit(date: date, utcOffset: offset))
            } else {
                unreadable += 1
            }
        }
        return (visits, unreadable)
    }

    private static func offset(of line: String) -> Int? {
        if line.hasSuffix("Z") { return 0 }
        let zone = line.suffix(6)
        let parts = zone.dropFirst().split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, let sign = zone.first, "+-".contains(sign) else { return nil }
        return (parts[0] * 3600 + parts[1] * 60) * (sign == "-" ? -1 : 1)
    }
}

struct BackupFile: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName("poop-log.csv")
    }
}
