import UIKit
import CoreImage

extension UIImage {
    func normalizedOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: size)) }
    }
}

// MARK: - 手相三线关节点锚定（纯函数，可单元测试）
// 掌心坐标系：原点＝腕点，纵轴 U＝腕→中指根（指向手指），横轴 V＝U 的垂线，
// 朝拇指侧为正（用 thumbCMC 定向，不依赖左右手）；纵向单位 L＝|腕→中指根|，
// 横向单位 W＝|食指根→小指根|。线用 (a, b) 表示：a＝腕 0 → 中指根 1，b＝拇指侧为正。
// 解剖依据：感情线＝远侧掌横纹，智慧线＝近侧掌横纹，生命线＝大鱼际纹。
// 输入 joints 为 Vision 归一化坐标（左下原点）；输出为画布相对坐标（左上原点 0-1）。
func palmFrame(joints: [String: CGPoint]) -> (origin: CGPoint, u: CGVector, v: CGVector, length: CGFloat, width: CGFloat)? {
    guard let wrist = joints["wrist"], let mm = joints["middleMCP"],
          let im = joints["indexMCP"], let lm = joints["littleMCP"],
          let tc = joints["thumbCMC"] else { return nil }
    let ux = mm.x - wrist.x; let uy = mm.y - wrist.y
    let len = (ux * ux + uy * uy).squareRoot()
    guard len > 0.05 else { return nil }
    let u = CGVector(dx: ux / len, dy: uy / len)
    var v = CGVector(dx: -u.dy, dy: u.dx)
    let toThumb = CGVector(dx: tc.x - wrist.x, dy: tc.y - wrist.y)
    if v.dx * toThumb.dx + v.dy * toThumb.dy < 0 { v = CGVector(dx: -v.dx, dy: -v.dy) }
    let wx = im.x - lm.x; let wy = im.y - lm.y
    let wid = (wx * wx + wy * wy).squareRoot()
    guard wid > 0.05 else { return nil }
    return (wrist, u, v, len, wid)
}

func anchoredPalmLines(joints: [String: CGPoint]) -> [[CGPoint]]? {
    guard let f = palmFrame(joints: joints) else { return nil }
    func p(_ a: CGFloat, _ b: CGFloat) -> CGPoint {
        let vx = f.origin.x + f.u.dx * a * f.length + f.v.dx * b * f.width
        let vy = f.origin.y + f.u.dy * a * f.length + f.v.dy * b * f.width
        return CGPoint(x: min(max(vx, 0), 1), y: min(max(1 - vy, 0), 1))
    }
    let heart = [p(0.80, -0.45), p(0.84, -0.15), p(0.85, 0.12), p(0.84, 0.33)]
    let head = [p(0.60, 0.42), p(0.60, 0.15), p(0.58, -0.15), p(0.58, -0.45)]
    let life = [p(0.62, 0.40), p(0.40, 0.24), p(0.22, 0.22), p(0.12, 0.35)]
    return [heart, head, life]
}

// MARK: - 平滑曲线（Catmull-Rom 采样，纯函数，可单元测试）
// 把锚点连成平滑曲线再画线：锚点仍是拖动控制点，采样点只用于画线，
// 避免 4 个锚点用直线段直接相连时出现折角。首尾段端点复用以固定切线。
func smoothLinePoints(_ anchors: [CGPoint], segmentsPerSpan: Int = 16) -> [CGPoint] {
    guard anchors.count >= 3 else { return anchors }
    var out: [CGPoint] = [anchors[0]]
    for i in 0..<(anchors.count - 1) {
        let p0 = anchors[max(i - 1, 0)]
        let p1 = anchors[i]
        let p2 = anchors[i + 1]
        let p3 = anchors[min(i + 2, anchors.count - 1)]
        for s in 1...segmentsPerSpan {
            let t = CGFloat(s) / CGFloat(segmentsPerSpan)
            let t2 = t * t
            let t3 = t2 * t
            let x = 0.5 * ((2 * p1.x) + (-p0.x + p2.x) * t + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 + (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3)
            let y = 0.5 * ((2 * p1.y) + (-p0.y + p2.y) * t + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 + (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3)
            out.append(CGPoint(x: x, y: y))
        }
    }
    // 末点直接取末锚点：t = 1 的公式值受浮点累计误差影响，末点会偏离锚点约 1e-16，
    // 线尾须与拖动圆点精确重合，故以锚点为准。
    out[out.count - 1] = anchors[anchors.count - 1]
    return out
}

// MARK: - 掌纹边缘贴合（把模板锚点吸到真实掌纹上）
// 原理：Vision/MediaPipe 只给关节点、没有掌纹输出；但掌纹是掌区最强的边缘。
// 复用掌纹参考描边的 CIEdges 结果做成 EdgeMap，锚点沿局部法线在小半径内
// 搜最强边缘并吸过去。吸不到（边缘太弱）就留在模板位置，不硬拽；
// 拖动圆点永远可以修正，贴合只是初始落位更准。控制点仍是每线 4 个，
// 记录与海报的“每线 4 点”格式不动。
struct EdgeMap {
    let width: Int
    let height: Int
    let values: [Float]  // 行主序，0-1，行 0 ＝图顶
    init(width: Int, height: Int, values: [Float]) {
        self.width = max(width, 1); self.height = max(height, 1)
        self.values = values
    }
    func strength(at p: CGPoint) -> CGFloat {
        guard p.x >= 0, p.x <= 1, p.y >= 0, p.y <= 1 else { return 0 }
        let fx = p.x * CGFloat(width - 1)
        let fy = p.y * CGFloat(height - 1)
        let x0 = Int(fx); let y0 = Int(fy)
        let x1 = min(x0 + 1, width - 1); let y1 = min(y0 + 1, height - 1)
        let tx = fx - CGFloat(x0); let ty = fy - CGFloat(y0)
        func v(_ x: Int, _ y: Int) -> CGFloat { CGFloat(values[y * width + x]) }
        let top = v(x0, y0) * (1 - tx) + v(x1, y0) * tx
        let bot = v(x0, y1) * (1 - tx) + v(x1, y1) * tx
        return top * (1 - ty) + bot * ty
    }
}

// 从边缘参考图（CIEdges＋透明底，全图同尺寸）取 alpha 做 EdgeMap；
// 下采样到最长边 512 以内，采样与计算都轻。坐标与画布一致（左上原点 0-1）。
func edgeMap(from image: UIImage, maxSide: Int = 512) -> EdgeMap? {
    guard let cg = image.cgImage, cg.width > 0, cg.height > 0 else { return nil }
    let scale = min(1, CGFloat(maxSide) / CGFloat(max(cg.width, cg.height)))
    let w = max(1, Int(CGFloat(cg.width) * scale))
    let h = max(1, Int(CGFloat(cg.height) * scale))
    guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    guard let data = ctx.data else { return nil }
    let bytes = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
    var values: [Float] = []
    values.reserveCapacity(w * h)
    for i in 0..<(w * h) {
        values.append(Float(bytes[i * 4 + 3]) / 255)
    }
    return EdgeMap(width: w, height: h, values: values)
}

// 单线贴合：每个锚点沿局部法线 ±radius 搜最强边缘，强度 ≥ threshold 才吸过去；
// 返回贴合后的线与吸动点数（吸动 < 0.002 视为未动）。
func snapLineToEdges(_ line: [CGPoint], edge: EdgeMap,
                     radius: CGFloat = 0.05, step: CGFloat = 0.004,
                     threshold: CGFloat = 0.30) -> (line: [CGPoint], moved: Int) {
    guard line.count >= 2 else { return (line, 0) }
    var out = line
    var moved = 0
    for i in line.indices {
        let prev = line[max(i - 1, 0)]
        let next = line[min(i + 1, line.count - 1)]
        var dx = next.x - prev.x; var dy = next.y - prev.y
        let len = (dx * dx + dy * dy).squareRoot()
        guard len > 0.001 else { continue }
        dx /= len; dy /= len
        let nx = -dy; let ny = dx
        let base = edge.strength(at: line[i])
        var bestT: CGFloat = 0
        var bestS = base
        var t = -radius
        while t <= radius + 0.0001 {
            let s = edge.strength(at: CGPoint(x: line[i].x + nx * t, y: line[i].y + ny * t))
            if s > bestS {
                bestS = s
                bestT = t
            }
            t += step
        }
        if bestS >= threshold, abs(bestT) > 0.002 {
            out[i] = CGPoint(x: line[i].x + nx * bestT, y: line[i].y + ny * bestT)
            moved += 1
        }
    }
    return (out, moved)
}

func snapPalmLines(_ lines: [[CGPoint]], edge: EdgeMap) -> (lines: [[CGPoint]], moved: [Int]) {
    var out: [[CGPoint]] = []
    var moved: [Int] = []
    for line in lines {
        let r = snapLineToEdges(line, edge: edge)
        out.append(r.line); moved.append(r.moved)
    }
    return (out, moved)
}

// MARK: - 掌纹参考描边（仅作视觉参考，不自动定线）
// 取掌区 ROI → CIEdges 提边缘 → 转透明底贴回全图同尺寸；界面以低透明度叠加，可开关。
func palmEdgeReferenceImage(from image: UIImage, joints: [String: CGPoint]) -> UIImage? {
    guard let cg = image.cgImage, !joints.isEmpty else { return nil }
    let xs = joints.values.map { $0.x }; let ys = joints.values.map { $0.y }
    guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return nil }
    let pad: CGFloat = 0.08
    let rx = max(minX - pad, 0); let ry = max(minY - pad, 0)
    let rw = min(maxX - minX + pad * 2, 1 - rx); let rh = min(maxY - minY + pad * 2, 1 - ry)
    let w = CGFloat(cg.width); let h = CGFloat(cg.height)
    let roi = CGRect(x: rx * w, y: ry * h, width: rw * w, height: rh * h)
    let ci = CIImage(cgImage: cg).cropped(to: roi)
    let edges = ci.applyingFilter("CIEdges", parameters: [kCIInputIntensityKey: 1.0])
        .applyingFilter("CIMaskToAlpha")
    let full = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 0))
        .cropped(to: CGRect(x: 0, y: 0, width: w, height: h))
    let composed = edges.composited(over: full)
    let ctx = CIContext(options: nil)
    guard let out = ctx.createCGImage(composed, from: CGRect(x: 0, y: 0, width: w, height: h)) else { return nil }
    return UIImage(cgImage: out, scale: image.scale, orientation: .up)
}

// MARK: - 面相五眼比例（纯函数，可单元测试）
// MediaPipe 478 点（左上原点 0-1）：左眼外角 33、内角 133；右眼内角 362、外角 263；
// 颧 234↔454。眼宽单位＝双眼眼宽均值；眼间距＝133↔362；面宽＝234↔454。
struct FiveEyesResult { var gapRatio: CGFloat; var faceRatio: CGFloat }

func fiveEyesRatios(points: [CGPoint]) -> FiveEyesResult? {
    guard points.count >= 478 else { return nil }
    func d(_ a: Int, _ b: Int) -> CGFloat {
        let dx = points[a].x - points[b].x; let dy = points[a].y - points[b].y
        return (dx * dx + dy * dy).squareRoot()
    }
    let eyeUnit = (d(33, 133) + d(263, 362)) / 2
    guard eyeUnit > 0.01 else { return nil }
    return FiveEyesResult(gapRatio: d(133, 362) / eyeUnit, faceRatio: d(234, 454) / eyeUnit)
}

// MARK: - 面相头姿矩阵（纯函数，可单元测试）
// 来源：MediaPipe FaceLandmarker 的 facialTransformationMatrixes（4x4，需
// options.outputFacialTransformationMatrixes = true 才输出）。矩阵把静态标准
// 脸模型映到当前脸（均匀缩放＋旋转＋平移，最后一行恒为 0 0 0 1）。
// 度量空间约定（官方 3D Face Transform 文档）：右手系，相机在原点朝 -Z，
// +X 朝画面右、+Y 朝上、+Z 朝向观者。旋转部分记 R = Rz(roll)·Ry(yaw)·Rx(pitch)，
// 则 roll = atan2(R[1][0], R[0][0])、yaw = atan2(-R[2][0], hypot(R[2][1], R[2][2]))、
// pitch = atan2(R[2][1], R[2][2])（0 起下标）。roll 为正＝头顶向画面左偏。
// 校验：图上眼线角 θ（33→263，左上原点 y 朝下，顺时针为正）应满足 roll ≈ -θ；
// 运行时两者差 > 0.35 rad 即以眼线为准（点位是图上几何真值，矩阵只是模型拟合）。
struct HeadPose { var roll: Double; var pitch: Double; var yaw: Double }

/// 从 3x3 旋转行（R[row][col]）分解头姿角；含均匀缩放时先按列归一化。零矩阵或形状不对返回 nil。
func headPoseAngles(rotationRows: [[Double]]) -> HeadPose? {
    guard rotationRows.count == 3, rotationRows.allSatisfy({ $0.count == 3 }) else { return nil }
    var r = rotationRows
    for c in 0..<3 {
        let len = (r[0][c] * r[0][c] + r[1][c] * r[1][c] + r[2][c] * r[2][c]).squareRoot()
        guard len > 1e-6 else { return nil }
        for row in 0..<3 { r[row][c] /= len }
    }
    let roll = atan2(r[1][0], r[0][0])
    let yaw = atan2(-r[2][0], (r[2][1] * r[2][1] + r[2][2] * r[2][2]).squareRoot())
    let pitch = atan2(r[2][1], r[2][2])
    return HeadPose(roll: roll, pitch: pitch, yaw: yaw)
}

/// 眼线 roll（与矩阵同一约定）：33→263 眼线角 θ 的负值。点数不足或眼距过小返回 nil。
func eyeLineRoll(points: [CGPoint]) -> Double? {
    guard points.count >= 478 else { return nil }
    let dx = points[263].x - points[33].x
    let dy = points[263].y - points[33].y
    guard (dx * dx + dy * dy).squareRoot() > 0.01 else { return nil }
    return -atan2(dy, dx)
}

/// 把点绕 center 旋转 angle（左上原点 y 朝下；angle 为正＝画面上顺时针）。
/// 头姿校正时传矩阵 roll：roll 为正＝头顶向画面左偏，正好把脸转回正。
func derotatePoints(_ points: [CGPoint], angle: Double, center: CGPoint) -> [CGPoint] {
    let c = cos(angle); let s = sin(angle)
    return points.map { p in
        let dx = p.x - center.x; let dy = p.y - center.y
        return CGPoint(x: center.x + dx * c - dy * s, y: center.y + dx * s + dy * c)
    }
}

/// Vision 76 点四区（Vision 归一化坐标，左下原点），供头姿校正第二遍使用。
struct VisionFaceRegions {
    var leftEyebrow: [CGPoint]; var rightEyebrow: [CGPoint]
    var nose: [CGPoint]; var faceContour: [CGPoint]
}

/// 按头姿 roll 校正眉/鼻底/下颌三线：先把 Vision 点换到左上原点、绕鼻区中心
/// 转回正，再取各区底边（与原口径一致：原 lowestY 取 Vision 坐标最小 y，
/// 即图上最下一点，换到左上原点就是最大 y）。返回三线相对图高的分数。
func poseCorrectedFaceMarks(regions: VisionFaceRegions, roll: Double) -> (brow: Double, nose: Double, chin: Double)? {
    guard !regions.leftEyebrow.isEmpty, !regions.rightEyebrow.isEmpty,
          !regions.nose.isEmpty, !regions.faceContour.isEmpty else { return nil }
    func flip(_ pts: [CGPoint]) -> [CGPoint] { pts.map { CGPoint(x: $0.x, y: 1 - $0.y) } }
    let nosePts = flip(regions.nose)
    let cx = nosePts.map { $0.x }.reduce(CGFloat(0), +) / CGFloat(nosePts.count)
    let cy = nosePts.map { $0.y }.reduce(CGFloat(0), +) / CGFloat(nosePts.count)
    let center = CGPoint(x: cx, y: cy)
    func bottomY(_ pts: [CGPoint]) -> CGFloat? {
        derotatePoints(flip(pts), angle: roll, center: center).map { $0.y }.max()
    }
    guard let lb = bottomY(regions.leftEyebrow), let rb = bottomY(regions.rightEyebrow),
          let n = bottomY(regions.nose), let c = bottomY(regions.faceContour) else { return nil }
    return (brow: Double((lb + rb) / 2), nose: Double(n), chin: Double(c))
}

/// 头姿提示行（度数取整）：侧倾已按矩阵/眼线校正；yaw/pitch 只按幅值提示，不改判定。
func poseSummaryText(pose: HeadPose, appliedRoll: Double, rollSource: String) -> String {
    func deg(_ r: Double) -> Int { Int((r * 180 / Double.pi).rounded()) }
    var text = "头姿：侧倾 \(deg(appliedRoll))°（\(rollSource)校正）· 转头 \(deg(pose.yaw))° · 俯仰 \(deg(pose.pitch))°"
    if abs(pose.yaw) > 0.26 { text += "；侧转较大，五眼比值仅供参考，请转正脸重拍" }
    if abs(pose.pitch) > 0.35 { text += "；低头/抬头较大，三停比例可能失真" }
    return text
}

