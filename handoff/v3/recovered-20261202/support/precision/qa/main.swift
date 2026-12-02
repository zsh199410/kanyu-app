import Foundation
func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) < 0.00001 }
var checks = 0
func check(_ value: @autoclosure () -> Bool, _ message: String) { precondition(value(), message); checks += 1 }
let r = V3PrecisionGeometry.fit(image: CGSize(width: 200, height: 100), in: CGRect(x: 20, y: 10, width: 300, height: 300))!
check(r == CGRect(x: 20, y: 85, width: 300, height: 150), "landscape fit")
check(V3PrecisionGeometry.normalized(CGPoint(x: 170, y: 160), in: r) == CGPoint(x: 0.5, y: 0.5), "center")
check(V3PrecisionGeometry.normalized(CGPoint(x: 170, y: 40), in: r) == nil, "reject tap outside image")
check(V3PrecisionGeometry.normalized(CGPoint(x: 20, y: 85), in: r) == .zero, "corner")
check(V3PrecisionGeometry.displayed(CGPoint(x: 1, y: 1), in: r) == CGPoint(x: 320, y: 235), "round trip corner")
check(V3PrecisionGeometry.displayed(CGPoint(x: 1.1, y: 0.5), in: r) == nil, "reject invalid normalized point")
check(V3PrecisionGeometry.fit(image: .zero, in: r) == nil, "reject zero image")
check(V3PrecisionGeometry.fit(image: CGSize(width: CGFloat.infinity, height: 20), in: r) == nil, "reject infinity")
check(V3PrecisionGeometry.bearing(nil) == nil, "unknown bearing stays unknown")
check(V3PrecisionGeometry.bearing(Double.nan) == nil, "reject NaN")
check(V3PrecisionGeometry.bearing(-30) == 330, "negative heading")
check(V3PrecisionGeometry.bearing(390) == 30, "overflow heading")
check(V3PrecisionGeometry.screenAngle(bearing: nil, index: 0, count: 24) == nil, "no fake sector")
check(V3PrecisionGeometry.screenAngle(bearing: 0, index: 24, count: 24) == nil, "invalid sector")
let up = V3PrecisionGeometry.radialPoint(center: CGPoint(x: 10, y: 10), radius: 5, radians: V3PrecisionGeometry.screenAngle(bearing: 0, index: 0, count: 8)!)!
check(near(up.x, 10) && near(up.y, 5), "north up")
let right = V3PrecisionGeometry.radialPoint(center: CGPoint(x: 10, y: 10), radius: 5, radians: V3PrecisionGeometry.screenAngle(bearing: 0, index: 2, count: 8)!)!
check(near(right.x, 15) && near(right.y, 10), "east right")
check(V3PrecisionGeometry.radialPoint(center: .zero, radius: -1, radians: 0) == nil, "reject negative radius")
print("PASS: \(checks)/\(checks) independent geometry checks; Foundation only, not iOS UI validation")
