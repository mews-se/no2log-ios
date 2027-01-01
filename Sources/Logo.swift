import SwiftUI

extension Color {
    static let amberTop = Color(red: 1, green: 0.78, blue: 0.28)
    static let amberBottom = Color(red: 0.72, green: 0.40, blue: 0.10)
}

extension LinearGradient {
    static let amber = LinearGradient(colors: [.amberTop, .amberBottom], startPoint: .top, endPoint: .bottom)
}

// three lines of a log, stacked, with a curl on top
struct PoopShape: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + x * side, y: origin.y + y * side)
        }

        var path = Path()
        for (width, y) in [(0.50, 0.34), (0.74, 0.565), (1.0, 0.79)] as [(CGFloat, CGFloat)] {
            let bar = CGRect(origin: point(0.5 - width / 2, y), size: CGSize(width: width * side, height: 0.185 * side))
            path.addRoundedRect(in: bar, cornerSize: CGSize(width: bar.height / 2, height: bar.height / 2),
                                style: .circular)
        }
        path.move(to: point(0.36, 0.30))
        path.addCurve(to: point(0.50, 0.03), control1: point(0.36, 0.17), control2: point(0.54, 0.17))
        path.addCurve(to: point(0.64, 0.30), control1: point(0.64, 0.08), control2: point(0.72, 0.22))
        path.addQuadCurve(to: point(0.36, 0.30), control: point(0.50, 0.315))
        path.closeSubpath()
        return path
    }
}

struct Logo: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                Circle()
                    .strokeBorder(LinearGradient.amber, lineWidth: side * 0.045)
                PoopShape()
                    .fill(LinearGradient.amber)
                    .frame(width: side * 0.52, height: side * 0.52)
                    .offset(y: -side * 0.015)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
