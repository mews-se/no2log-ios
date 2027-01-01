import XCTest
@testable import No2Log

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
    }

    func testStreakSurvivesTheMorningBeforeTheFirstVisit() {
        let times = ["2026-02-27T08:00", "2026-02-28T08:00", "2026-03-01T08:00"]
        XCTAssertEqual(stats(times, now: "2026-03-02T06:00").currentStreak, 3)
        XCTAssertEqual(stats(times, now: "2026-03-03T06:00").currentStreak, 0)
        XCTAssertEqual(stats(times, now: "2026-03-02T06:00").longestStreak?.count, 3)
    }

    func testFirstVisitLeavesTheSmallHoursToTheNightBefore() {
        // friday, saturday, sunday, and a monday with nothing but the small hours
        let s = stats(["2026-05-01T07:00", "2026-05-01T12:00", "2026-05-02T02:00", "2026-05-02T09:00",
                       "2026-05-03T10:00", "2026-05-04T03:59"], now: "2026-05-05T12:00")
        XCTAssertEqual(s.rhythm.times, [7 * 3600, 9 * 3600, 10 * 3600])
        XCTAssertEqual(s.rhythm.days, 4)
        XCTAssertEqual(s.rhythm.time(by: 0.5), 9 * 3600)
        XCTAssertNil(s.rhythm.time(by: 1))
        XCTAssertEqual(s.rhythm.weekendShift, 2.5 * 3600)
    }

    func testUsualWindowIsTheMiddleHalf() {
        let times = ["04:10", "05:20", "05:30", "05:40", "05:50", "05:51", "05:52", "05:55"]
        let s = stats(times.enumerated().map { "2026-05-0\($0 + 1)T\($1)" }, now: "2026-05-09T12:00")
        XCTAssertEqual(s.rhythm.window, (5 * 3600 + 20 * 60)...(5 * 3600 + 51 * 60))
    }

    func testGapsAndDaySpread() {
        let s = stats(["2026-05-01T08:00", "2026-05-01T20:00", "2026-05-03T08:00", "2026-05-04T08:00"],
                      now: "2026-05-04T12:00")
        XCTAssertEqual(s.gaps.map { $0.seconds / 3600 }, [12, 36, 24])
        XCTAssertEqual(s.daySpread, [1, 2, 1, 0])
    }

    func testClockAndTimetable() {
        // a friday
        let s = stats(["2026-05-01T00:10", "2026-05-01T23:45"], now: "2026-05-04T12:00")
        XCTAssertEqual(s.halfHours.first, 1)
        XCTAssertEqual(s.halfHours.last, 1)
        XCTAssertEqual(s.timetable[4][0], 1)
        XCTAssertEqual(s.timetable[4][23], 1)
        XCTAssertEqual(s.timetable.joined().reduce(0, +), 2)
    }

    func testUselessFacts() {
        // two visits on the first day, one a day for the next three, nothing on the fifth of may
        let s = stats(["2026-05-01T07:31", "2026-05-01T08:30", "2026-05-02T07:31", "2026-05-03T23:58",
                       "2026-05-04T11:11", "2026-05-06T11:11"], now: "2026-05-07T12:00")
        XCTAssertEqual(s.missingHours.count, 20)
        XCTAssertEqual(s.closestToMidnight, wall("2026-05-03T23:58"))
        XCTAssertEqual(s.longestRunOfOnes, wall("2026-05-02T00:00").day..<wall("2026-05-05T00:00").day)
        XCTAssertEqual(s.repeats, [wall("2026-05-02T07:31")])
        XCTAssertEqual(s.encores, 1)
        XCTAssertEqual(s.oddMinutes, 4)
        // on a clock with 12 hours as well as one with 24
        XCTAssertEqual(s.mirrorTimes, [wall("2026-05-04T11:11"), wall("2026-05-06T11:11")])
        XCTAssertNil(stats(["2026-05-01T23:29"], now: "2026-05-02T12:00").closestToMidnight)
        let titles = Fact.all(s, day: Fmt.shortDay, days: { Fmt.days($0, year: false) }).map(\.title)
        XCTAssertTrue(titles.contains("18 min lost to the phone"), "\(titles)")
    }

    func testWaterInEuropeAndTheUS() {
        XCTAssertEqual(Fact.water(visits: 1), "6 litres in Europe, 10 in the US")
        XCTAssertEqual(Fact.water(visits: 49), "294 litres in Europe, 480 in the US")
        XCTAssertEqual(Fact.water(visits: 50), "2 bathtubs in Europe, 3 in the US")
        XCTAssertEqual(Fact.water(visits: 626), "25 bathtubs in Europe, 41 in the US")
    }

    func testBarsCoverEmptyMonths() {
        let s = stats(["2026-01-05T08:00", "2026-03-05T08:00"], year: 2026, now: "2026-12-31T12:00")
        let bars = s.bars(by: .month, in: Calendar.wall.dateInterval(of: .year, for: wall("2026-06-01T00:00")))
        XCTAssertEqual(bars.map(\.count), [1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        // january counts from the first entry, december until yesterday
        XCTAssertEqual(bars.map(\.days), [27, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 30])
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
