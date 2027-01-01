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

    private static let hourWeights = [1, 1, 0, 1, 1, 2, 10, 60, 34, 20, 14, 9, 8, 7, 5, 4, 8, 14, 8, 4, 3, 4, 7, 3]

    @MainActor
    static func container() -> ModelContainer {
        let container = try! ModelContainer(for: Visit.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        var random = Generator()
        let hours = hourWeights.enumerated().flatMap { Array(repeating: $0.offset, count: $0.element) }
        let now = Date.wallNow
        for day in now.day - 730...now.day {
            let count = [0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 4].randomElement(using: &random)!
            for _ in 0..<count {
                let minute = hours.randomElement(using: &random)! * 60 + Int.random(in: 0..<60, using: &random)
                let wall = Date(day: day).addingTimeInterval(TimeInterval(minute * 60))
                if wall < now { container.mainContext.insert(Visit(wall: wall)) }
            }
        }
        return container
    }
}
#endif
