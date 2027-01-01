import Foundation

// Meeus, Astronomical Algorithms, chapter 49, the larger terms: good to a few minutes
enum Moon {
    static func fullMoon(_ lunation: Int) -> Date {
        let k = Double(lunation) + 0.5
        let t = k / 1236.85
        func rad(_ degrees: Double) -> Double { degrees * .pi / 180 }

        let e = 1 - 0.002516 * t - 0.0000074 * t * t
        let sun = rad(2.5534 + 29.10535670 * k)
        let moon = rad(201.5643 + 385.81693528 * k + 0.0107582 * t * t)
        let node = rad(160.7108 + 390.67050284 * k - 0.0016118 * t * t)

        var julian = 2451550.09766 + 29.530588861 * k + 0.00015437 * t * t
        julian += -0.40614 * sin(moon) + 0.17302 * e * sin(sun) + 0.01614 * sin(2 * moon)
        julian += 0.01043 * sin(2 * node) + 0.00734 * e * sin(moon - sun) - 0.00515 * e * sin(moon + sun)
        julian += 0.00209 * e * e * sin(2 * sun) - 0.00111 * sin(moon - 2 * node) - 0.00057 * sin(moon + 2 * node)
        julian += 0.00056 * e * sin(2 * moon + sun) - 0.00042 * sin(3 * moon)
        return Date(timeIntervalSince1970: (julian - 2440587.5) * 86400)
    }

    // the day it is full on the phone's own clock
    static func fullMoonDays(in days: Range<Int>) -> [Int] {
        guard !days.isEmpty else { return [] }
        // lunation 0 was the new moon of 6 January 2000, 361 days before day 0
        let first = Int((Double(days.lowerBound + 361) / 29.530588861).rounded(.down)) - 1
        let last = Int((Double(days.upperBound + 361) / 29.530588861).rounded(.up)) + 1
        return (first...last).map { lunation in
            let moon = fullMoon(lunation)
            return moon.addingTimeInterval(TimeInterval(TimeZone.current.secondsFromGMT(for: moon))).day
        }.filter(days.contains)
    }
}
