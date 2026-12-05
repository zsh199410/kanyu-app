import SwiftUI

// Deterministic, bounded decorative particles. No continuous animation while offscreen/backgrounded.
public struct XL14Particles: View {
    let page: XL14Page; let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    public init(page: XL14Page, active: Bool = true) { self.page = page; self.active = active }
    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/24, paused: reduceMotion || !active || scenePhase != .active)) { context in
            Canvas { c, size in
                let t = reduceMotion || !active || scenePhase != .active ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60)
                for i in 0..<28 {
                    let n = Double(i), x = (n * 0.61803398875).truncatingRemainder(dividingBy: 1), y = (n * 0.41421356237 + t/60).truncatingRemainder(dividingBy: 1)
                    let r = CGFloat(0.7 + Double(i % 4)*0.45), alpha = 0.16 + 0.30*(0.5+0.5*sin(n + t*Double.pi/3))
                    let rect = CGRect(x: size.width*CGFloat(x)-r, y: size.height*CGFloat(y)-r, width: r*2, height: r*2)
                    c.fill(Path(ellipseIn: rect), with: .color(XL14Palette.gold.opacity(alpha)))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
public struct XL14GoldSweep: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    public init(active: Bool) { self.active = active }
    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/24, paused: reduceMotion || !active || scenePhase != .active)) { context in
            GeometryReader { g in
                let f = reduceMotion || !active || scenePhase != .active ? 0.5 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4)/4
                LinearGradient(colors: [.clear, XL14Palette.gold.opacity(0.38), .clear], startPoint: .leading, endPoint: .trailing).frame(width: g.size.width*0.32).rotationEffect(.degrees(20)).offset(x: g.size.width*CGFloat(f*1.4-0.35))
            }.clipped()
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
