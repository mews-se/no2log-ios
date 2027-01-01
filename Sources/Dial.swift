import SwiftUI

// the ring of the logo as a 24 hour clock, midnight at the top, a spoke per half hour
struct Dial: View {
    let halfHours: [Int]
    let count: Int

    var body: some View {
        let top = CGFloat(max(halfHours.max() ?? 1, 1))
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let labels = [0, 6, 12, 18].map { hour in
                    (hour: hour, text: context.resolve(Text(Fmt.hour(hour)).font(.caption.weight(.medium)).foregroundStyle(.secondary)))
                }
                // "6 PM" is wider than "18", so the ring gives way to what the clock needs
                let widest = labels.map { $0.text.measure(in: size).width }.max() ?? 0
                let radius = min(size.width, size.height) / 2 - max(26, widest + 9)
                let ring = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                let amber = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: [Color.amberTop, Color.amberBottom]),
                    startPoint: CGPoint(x: center.x, y: ring.minY), endPoint: CGPoint(x: center.x, y: ring.maxY))

                func point(_ turn: CGFloat, _ distance: CGFloat) -> CGPoint {
                    let angle = turn * 2 * .pi - .pi / 2
                    return CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
                }

                context.stroke(Path(ellipseIn: ring), with: amber, lineWidth: 6)
                for (index, value) in halfHours.enumerated() {
                    let turn = (CGFloat(index) + 0.5) / 48
                    var spoke = Path()
                    spoke.move(to: point(turn, radius - 11))
                    // the square root keeps the quiet hours visible next to the rush
                    let length = value == 0 ? 0.5 : 6 + sqrt(CGFloat(value) / top) * radius * 0.42
                    spoke.addLine(to: point(turn, radius - 11 - length))
                    context.stroke(spoke, with: value == 0 ? .color(.secondary.opacity(0.4)) : amber,
                                   style: StrokeStyle(lineWidth: value == 0 ? 2.5 : radius * 0.045, lineCap: .round))
                }
                for (hour, text) in labels {
                    let aside = hour % 12 == 6
                    context.draw(text, at: point(CGFloat(hour) / 24, radius + (aside ? 9 : 16)),
                                 anchor: !aside ? .center : hour == 6 ? .leading : .trailing)
                }
            }
            // drawn to measure, larger text would not fit
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            VStack(spacing: 0) {
                Text(count.formatted(.number.locale(.app)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                Text(count == 1 ? "visit" : "visits")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Fmt.count(count, "visit", "visits")))
    }
}

// the week as a timetable: a row per weekday, a dot per hour
struct Timetable: View {
    let rows: [[Int]]

    var body: some View {
        let top = CGFloat(max(rows.joined().max() ?? 1, 1))
        let order = (0..<7).map { ($0 + Calendar.wall.firstWeekday + 5) % 7 }
        Canvas { context, size in
            let left: CGFloat = 36
            let column = (size.width - left) / 24
            let row = (size.height - 20) / 7
            for (line, weekday) in order.enumerated() {
                let y = (CGFloat(line) + 0.5) * row
                context.draw(Text(Fmt.weekday(weekday).prefix(3)).font(.caption).foregroundStyle(.secondary),
                             at: CGPoint(x: 0, y: y), anchor: .leading)
                for (hour, value) in rows[weekday].enumerated() {
                    let side = value == 0 ? 2 : 3.5 + (min(column, row) - 4) * sqrt(CGFloat(value) / top)
                    let dot = CGRect(x: left + (CGFloat(hour) + 0.5) * column - side / 2, y: y - side / 2,
                                     width: side, height: side)
                    context.fill(Path(ellipseIn: dot),
                                 with: value == 0 ? .color(.secondary.opacity(0.35)) : .color(.accentColor))
                }
            }
            for hour in [0, 6, 12, 18] {
                context.draw(Text(Fmt.hour(hour)).font(.caption).foregroundStyle(.secondary),
                             at: CGPoint(x: left + (CGFloat(hour) + 0.5) * column, y: size.height),
                             anchor: .bottom)
            }
        }
        .frame(height: 146)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}
