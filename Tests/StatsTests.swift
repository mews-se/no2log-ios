import XCTest
@testable import PoopLog

final class StatsTests: XCTestCase {
    private func wall(_ text: String) -> Date {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: text + ":00Z")!
    }

    private func stats(_ times: [String], year: Int? = nil, now: String) -> Stats {
        let stamps = times.map { Stamp(date: wall($0), wall: wall($0)) }
        let period = year.map { Calendar.wall.dateInterval(of: .year, for: wall("\($0)-06-01T00:00"))! }
        return Stats(stamps, in: period, now: wall(now))
    }

    func testDayCountStartsAtTheFirstEntryAndLeavesAnEmptyTodayOut() {
        let s = stats(["2026-03-10T08:00", "2026-03-12T08:00", "2026-03-12T19:00"], year: 2026, now: "2026-03-14T12:00")
        XCTAssertEqual(s.days.count, 4)
        XCTAssertEqual(s.activeDays, 2)
        XCTAssertEqual(s.perDayAverage, 0.75)
        XCTAssertEqual(s.currentStreak, 0)
    }

    func testAFinishedYearCountsToItsLastDay() {
        let s = stats(["2025-12-31T08:00", "2026-01-01T08:00", "2027-01-01T08:00"], year: 2026, now: "2027-02-01T12:00")
        XCTAssertEqual(s.count, 1)
        XCTAssertEqual(s.days.count, 365)
        XCTAssertEqual(s.longestBreak?.count, 364)
    }

    func testStreakSurvivesTheMorningBeforeTheFirstVisit() {
        let times = ["2026-02-27T08:00", "2026-02-28T08:00", "2026-03-01T08:00"]
        XCTAssertEqual(stats(times, now: "2026-03-02T06:00").currentStreak, 3)
        XCTAssertEqual(stats(times, now: "2026-03-03T06:00").currentStreak, 0)
        XCTAssertEqual(stats(times, now: "2026-03-02T06:00").longestStreak?.count, 3)
    }

    func testEarliestAndLatestTurnAtFour() {
        let s = stats(["2026-05-01T03:30", "2026-05-02T04:30", "2026-05-03T23:50"], now: "2026-05-04T12:00")
        XCTAssertEqual(s.earliest, wall("2026-05-02T04:30"))
        XCTAssertEqual(s.latest, wall("2026-05-01T03:30"))
        XCTAssertEqual(s.nightCount, 2)
    }

    func testOfficeHoursAndWeekend() {
        // friday 16:59 and 17:00, saturday 10:00
        let s = stats(["2026-05-01T16:59", "2026-05-01T17:00", "2026-05-02T10:00"], now: "2026-05-04T12:00")
        XCTAssertEqual(s.workCount, 1)
        XCTAssertEqual(s.weekendCount, 1)
        XCTAssertEqual(s.weekdays, [0, 0, 0, 0, 2, 1, 0])
    }

    func testOccasions() {
        let s = stats(["2026-02-13T08:00", "2026-06-19T08:00", "2026-12-24T08:00", "2026-12-24T20:00"],
                      now: "2026-12-30T12:00")
        XCTAssertEqual(s.occasions.map(\.name), ["Midsummer Eve", "Christmas Eve", "Friday the 13th"])
        XCTAssertEqual(s.occasions.map(\.count), [1, 2, 1])
    }

    func testFullMoons() {
        let known = ["2026-01-03T10:03", "2026-03-03T11:38", "2026-05-01T17:23", "2026-05-31T08:45",
                     "2026-08-28T04:18", "2026-12-24T01:28"]
        let computed = (320...335).map(Moon.fullMoon)
        for moon in known.map(wall) {
            XCTAssertTrue(computed.contains { abs($0.timeIntervalSince(moon)) < 600 }, "\(moon)")
        }
        let year = Date(day: 0).day + 9131..<9496
        XCTAssertEqual(Moon.fullMoonDays(in: year).count, 13)
    }

    func testBarsCoverEmptyMonths() {
        let s = stats(["2026-01-05T08:00", "2026-03-05T08:00"], year: 2026, now: "2026-12-31T12:00")
        let bars = s.bars(by: .month, in: Calendar.wall.dateInterval(of: .year, for: wall("2026-06-01T00:00")))
        XCTAssertEqual(bars.map(\.count), [1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    }

    func testBackupRoundTripKeepsTheZone() {
        let visits = [Visit(date: wall("2026-06-23T05:31"), utcOffset: 7200),
                      Visit(date: wall("2026-07-01T12:00"), utcOffset: -12600),
                      Visit(date: wall("2026-07-02T12:00"), utcOffset: 0)]
        let text = Backup.write(visits)
        XCTAssertTrue(text.contains("2026-06-23T07:31:00+02:00"))
        let (read, unreadable) = Backup.read(text + "hello\r\n")
        XCTAssertEqual(read.map(\.stamp), visits.map(\.stamp))
        XCTAssertEqual(unreadable, 1)
    }

    func testEditingKeepsAForeignZone() {
        let foreign = TimeZone.current.secondsFromGMT(for: wall("2026-06-23T05:31")) + 3600
        let visit = Visit(date: wall("2026-06-23T05:31"), utcOffset: foreign)
        visit.setWall(wall("2026-06-23T09:00"))
        XCTAssertEqual(visit.utcOffset, foreign)
        XCTAssertEqual(visit.wall, wall("2026-06-23T09:00"))
    }
}
