import SwiftUI
import JieqiCore

/// 水墨淡彩的月轮。亮面在右是渐盈，在左是渐亏，不做成照片。
struct MoonDisc: View {
    var lunarDay: Int

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) * 0.46
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let disc = Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            let full = lunarDay == 15 || lunarDay == 16
            // 望日的月色比宣纸更深一点，仍是矿物黄，不是照片。
            let shadow = Color(red: 0.50, green: 0.44, blue: 0.36).opacity(full ? 0.16 : 0.34)
            let lit = full
                ? Color(red: 0.89, green: 0.75, blue: 0.44)
                : Color(red: 0.95, green: 0.90, blue: 0.76)
            let ink = Color(red: 0.28, green: 0.22, blue: 0.16).opacity(full ? 0.78 : 0.5)
            context.fill(disc, with: .color(shadow))
            context.drawLayer { layer in
                layer.clip(to: disc)
                layer.fill(
                    litPath(center: center, radius: radius, lunarDay: lunarDay),
                    with: .color(lit)
                )
            }
            context.stroke(disc, with: .color(ink), lineWidth: full ? 1.35 : 1)
        }
    }

    /// 初一附近几乎全暗，十五前后接近全亮。
    private func litPath(center: CGPoint, radius: CGFloat, lunarDay: Int) -> Path {
        let waxing = MoonDiscGeometry.isWaxing(lunarDay: lunarDay)
        let cosine = MoonDiscGeometry.terminatorOffset(lunarDay: lunarDay)
        var path = Path()
        let steps = 48
        func point(theta: Double, xRadius: CGFloat) -> CGPoint {
            CGPoint(
                x: center.x + xRadius * CGFloat(cos(theta)),
                y: center.y + radius * CGFloat(sin(theta))
            )
        }
        if waxing {
            path.move(to: point(theta: -.pi / 2, xRadius: radius))
            for index in 1...steps {
                let theta = -.pi / 2 + Double.pi * Double(index) / Double(steps)
                path.addLine(to: point(theta: theta, xRadius: radius))
            }
            for index in stride(from: steps, through: 0, by: -1) {
                let theta = -.pi / 2 + Double.pi * Double(index) / Double(steps)
                path.addLine(to: point(theta: theta, xRadius: CGFloat(cosine) * radius))
            }
        } else {
            path.move(to: point(theta: -.pi / 2, xRadius: radius))
            for index in 1...steps {
                let theta = -.pi / 2 - Double.pi * Double(index) / Double(steps)
                path.addLine(to: point(theta: theta, xRadius: radius))
            }
            for index in stride(from: steps, through: 0, by: -1) {
                let theta = -.pi / 2 - Double.pi * Double(index) / Double(steps)
                path.addLine(to: point(theta: theta, xRadius: CGFloat(cosine) * radius))
            }
        }
        path.closeSubpath()
        return path
    }
}
