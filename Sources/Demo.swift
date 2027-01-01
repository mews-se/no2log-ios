#if DEBUG
import Foundation
import SwiftData

// launch with -demo for two made-up years in memory, the real log untouched
enum Demo {
    private struct Generator: RandomNumberGenerator {
        var state: UInt64 = 20260101
        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }

    @MainActor
    static func container() -> ModelContainer {
        let container = try! ModelContainer(for: Visit.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        var random = Generator()
        let now = Date.wallNow
        for day in now.day - 730...now.day {
            let count = [0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 4].randomElement(using: &random)!
            // up around half past seven, an hour and a half later on weekends
            let morning = Date(day: day).weekday < 5 ? 450 : 540
            let spread = (0..<4).map { _ in Int.random(in: -50...50, using: &random) }.reduce(0, +) / 2
            for visit in 0..<count {
                let minute = visit == 0 ? morning + spread : Int.random(in: 600..<1420, using: &random)
                let wall = Date(day: day).addingTimeInterval(TimeInterval(minute * 60))
                if wall < now { container.mainContext.insert(Visit(wall: wall)) }
            }
        }
        return container
    }
}
#endif
