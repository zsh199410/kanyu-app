import Foundation

/// Presentation-only geometry for an imported plan. No orientation is assumed
/// when the owner has not supplied one; no score or metaphysical result is made.
enum V3PrecisionGeometry {
    static func fit(image: CGSize, in bounds: CGRect) -> CGRect? {
        guard image.width.isFinite, image.height.isFinite,
              bounds.width.isFinite, bounds.height.isFinite,
              bounds.origin.x.isFinite, bounds.origin.y.isFinite,
              image.width > 0, image.height > 0,
              bounds.width > 0, bounds.height > 0 else { return nil }
        let scale = min(bounds.width / image.width, bounds.height / image.height)
        let width = image.width * scale, height = image.height * scale
        return CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2,
                      width: width, height: height)
    }

    static func normalized(_ point: CGPoint, in rect: CGRect) -> CGPoint? {
        guard rect.width > 0, rect.height > 0,
              point.x.isFinite, point.y.isFinite,
              rect.width.isFinite, rect.height.isFinite,
              rect.origin.x.isFinite, rect.origin.y.isFinite,
              point.x >= rect.minX, point.x <= rect.maxX,
              point.y >= rect.minY, point.y <= rect.maxY else { return nil }
        return CGPoint(x: (point.x - rect.minX) / rect.width,
                       y: (point.y - rect.minY) / rect.height)
    }

    static func displayed(_ normalized: CGPoint, in rect: CGRect) -> CGPoint? {
        guard normalized.x.isFinite, normalized.y.isFinite,
              (0...1).contains(normalized.x), (0...1).contains(normalized.y),
              rect.width > 0, rect.height > 0,
              rect.width.isFinite, rect.height.isFinite,
              rect.origin.x.isFinite, rect.origin.y.isFinite else { return nil }
        return CGPoint(x: rect.minX + normalized.x * rect.width,
                       y: rect.minY + normalized.y * rect.height)
    }

    static func bearing(_ degrees: Double?) -> Double? {
        guard let degrees, degrees.isFinite else { return nil }
        let remainder = degrees.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }

    /// Screen angle: 0° bearing is up, angles increase clockwise.
    static func screenAngle(bearing degrees: Double?, index: Int, count: Int) -> Double? {
        guard let degrees = bearing(degrees), count > 0, index >= 0, index < count else { return nil }
        return (degrees + Double(index) * 360 / Double(count) - 90) * .pi / 180
    }

    static func radialPoint(center: CGPoint, radius: CGFloat, radians: Double) -> CGPoint? {
        guard center.x.isFinite, center.y.isFinite, radius.isFinite, radius >= 0, radians.isFinite else { return nil }
        return CGPoint(x: center.x + radius * CGFloat(cos(radians)),
                       y: center.y + radius * CGFloat(sin(radians)))
    }
}
