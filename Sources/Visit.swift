import Foundation
import SwiftData

@Model
final class Visit {
    var date: Date = Date.now
    // seconds from GMT where it was logged, so seven in the morning stays seven after a trip
    var utcOffset: Int = 0

    // whole seconds, which is what the backup file carries
    init(date: Date = .now, utcOffset: Int? = nil) {
        self.date = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
        self.utcOffset = utcOffset ?? TimeZone.current.secondsFromGMT(for: date)
    }

    convenience init(wall: Date) {
        self.init()
        setWall(wall)
    }

    // what the clock on the wall said, to be read with Calendar.wall
    var wall: Date { date.addingTimeInterval(TimeInterval(utcOffset)) }

    var stamp: Stamp { Stamp(date: date, wall: wall) }

    // an entry from another time zone keeps its zone, all others follow the phone's
    func setWall(_ wall: Date) {
        if utcOffset == TimeZone.current.secondsFromGMT(for: date) {
            let guess = wall.addingTimeInterval(-TimeInterval(TimeZone.current.secondsFromGMT(for: wall)))
            utcOffset = TimeZone.current.secondsFromGMT(for: guess)
        }
        date = wall.addingTimeInterval(-TimeInterval(utcOffset))
    }
}

struct Stamp: Hashable {
    let date: Date
    let wall: Date
}

extension Calendar {
    // wall times are kept as if they were GMT, so every day is 24 hours long
    static let wall: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = .app
        calendar.firstWeekday = Calendar.current.firstWeekday
        calendar.minimumDaysInFirstWeek = Calendar.current.minimumDaysInFirstWeek
        return calendar
    }()
}

extension Date {
    static var wallNow: Date {
        Date.now.addingTimeInterval(TimeInterval(TimeZone.current.secondsFromGMT()))
    }

    // days since 1 January 2001, which was a Monday
    var day: Int { Int((timeIntervalSinceReferenceDate / 86400).rounded(.down)) }

    init(day: Int) { self.init(timeIntervalSinceReferenceDate: TimeInterval(day) * 86400) }

    var secondOfDay: Int { Int(timeIntervalSinceReferenceDate.rounded(.down)) - day * 86400 }
}
