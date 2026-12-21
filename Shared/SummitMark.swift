import SwiftUI

/// The app icon's mark (a summit, its switchback trail and the red summit dot), drawn as vectors in the icon's 1000 x 1000 design space
/// (see `Tools/make_icons.py`, which draws the same shapes into the PNG icons). Used in the Mac sidebar header.
struct SummitMark: View {
    var size: CGFloat = 44

    private static let light: [CGPoint] = [(-90, 1010), (500, 250), (562, 1070), (-90, 1070)].map { CGPoint(x: $0.0, y: $0.1) }
    private static let shade: [CGPoint] = [(500, 250), (1090, 910), (1090, 1070), (562, 1070)].map { CGPoint(x: $0.0, y: $0.1) }
    private static let trail: [CGPoint] = [(380, 1090), (190, 950), (440, 820), (260, 700), (470, 560), (497, 300)].map { CGPoint(x: $0.0, y: $0.1) }

    var body: some View {
        Canvas { ctx, sz in
            let k = sz.width / 1000
            func path(_ pts: [CGPoint], closed: Bool) -> Path {
                var p = Path()
                for (i, pt) in pts.enumerated() {
                    let q = CGPoint(x: pt.x * k, y: pt.y * k)
                    if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
                }
                if closed { p.closeSubpath() }
                return p
            }
            ctx.fill(path(Self.shade, closed: true), with: .color(Color(hex: 0x7ea695)))
            ctx.fill(path(Self.light, closed: true), with: .color(Color(hex: 0xf3f7f4)))
            ctx.stroke(path(Self.trail, closed: false), with: .color(Color(hex: 0xe0533d)),
                       style: StrokeStyle(lineWidth: 86 * k, lineCap: .round, lineJoin: .round))
            let r = 62 * k
            ctx.fill(Path(ellipseIn: CGRect(x: 500 * k - r, y: 266 * k - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0xe0533d)))
        }
        .frame(width: size, height: size)
        .background(LinearGradient(colors: [Color(hex: 0x25503f), Color(hex: 0x11261e)], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 0.5))
        .accessibilityHidden(true)
    }
}
