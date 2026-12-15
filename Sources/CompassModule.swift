// CompassModule.swift — 独立罗盘页（G4 罗盘实测，2026-11-08）
// App 独立罗盘：CoreLocation（CLLocationManager heading）＋ CMMotionManager 融合取向；
// 磁北／真北切换、二十四山环随转动实时旋转、锁定后带入堪舆案件与户型压盘器。
// 磁偏角口径：首选设备自身真北（CLHeading.trueHeading，系统内建 WMM 校正），
// 实测磁偏角＝true−magnetic；仅当真北不可用时用本机 WMM2025 现算（CompassDeclination，
// 与 Web app/compass.py 同式，系数表见 CompassWMMTable，由生成器从 Python 引擎原样生成）。
// 梁平默认坐标 30.654°N、107.770°E（梁平区政府坐标，英文维基 Liangping District）。
// 坐向口径与 FengshuiEngine / CompassMath 同式：0°＝子山正北；坐山度数＝罗盘
// 「大门外朝内」真北读数；向山＝坐山＋12 山；锁定只输出真北坐山度数入盘。
// 传感器真机行为（CLLocationManager／CMMotionManager 采样、校准提示）本地无真机无法验证，
// 见本文件底部与汇报缺口段；采样门控与精度提示沿用案内 CompassView 同标准。
import SwiftUI
import CoreLocation
import CoreMotion
import UIKit

enum CompassManualDeclinationInput {
    /// nil 表示留空自动；invalid 表示已填写但不可用于校正。
    static func value(_ input: String) -> Double? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let value = Double(text), value.isFinite,
              (-180.0...180.0).contains(value) else { return nil }
        return value
    }

    static func isInvalid(_ input: String) -> Bool {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return !text.isEmpty && value(text) == nil
    }
}

// MARK: - WMM2025 磁偏角现算（Swift 移植，与 Web app/compass.py 同式）
//
// 两个 a 不可混用：球谐展开用 WMM 地磁参考半径 a＝6,371,200 m（CompassWMMTable.referenceRadius），
// 大地纬度→地心纬度的椭球换算用 WGS84 长半轴 6,378,137 m。2026-11-08 Python 端实测教训：
// 误用 6378137 作展开半径，全场系统性偏大 (6378137/6371200)^(n+2)≈＋0.33%～＋0.55%，
// NOAA §1.5 例 D 差 0.039°、Z′ 差 −168 nT；改回 6371200 后 §1.5 例与 §1.4 两极点值均对至 ±0.1 nT。
enum CompassDeclination {
    static let liangpingLat = 30.654
    static let liangpingLon = 107.770
    static let maxDegree = 12
    static let referenceRadius = CompassWMMTable.referenceRadius
    static let wgs84A = CompassWMMTable.wgs84A
    static let wgs84F = CompassWMMTable.wgs84F

    /// Schmidt 半归一化勒让德函数 P[n][m] 及其对地心纬度的导数 dP[n][m]。
    /// 递推与 Python _legendre 同式（Ferrers 三项递推须乘 Schmidt 归一化比值，
    /// 否则算出的是未归一化的 Ferrers 函数）。
    static func legendre(sinPhi: Double, cosPhi: Double) -> (p: [[Double]], dp: [[Double]]) {
        let nmax = maxDegree
        var p = [[Double]](repeating: [Double](repeating: 0.0, count: nmax + 1), count: nmax + 1)
        var dp = [[Double]](repeating: [Double](repeating: 0.0, count: nmax + 1), count: nmax + 1)
        let s = sinPhi
        let c = cosPhi
        p[0][0] = 1.0
        p[1][0] = s
        p[1][1] = c
        dp[1][0] = c
        dp[1][1] = -s
        for n in 2...nmax {
            p[n][0] = (Double(2 * n - 1) * s * p[n - 1][0] - Double(n - 1) * p[n - 2][0]) / Double(n)
            dp[n][0] = (Double(2 * n - 1) * (s * dp[n - 1][0] + c * p[n - 1][0]) - Double(n - 1) * dp[n - 2][0]) / Double(n)
            for m in 1...n {
                if m == n {
                    let f = sqrt(Double(2 * n - 1) / Double(2 * n))
                    p[n][m] = c * p[n - 1][m - 1] * f
                    dp[n][m] = f * (c * dp[n - 1][m - 1] - s * p[n - 1][m - 1])
                } else {
                    let f1 = sqrt(Double(n - m) / Double(n + m))
                    let f2 = sqrt(Double(n - m) * Double(n - m - 1) / (Double(n + m) * Double(n + m - 1)))
                    p[n][m] = (Double(2 * n - 1) * s * p[n - 1][m] * f1 - Double(n + m - 1) * p[n - 2][m] * f2) / Double(n - m)
                    dp[n][m] = (Double(2 * n - 1) * (s * dp[n - 1][m] + c * p[n - 1][m]) * f1 - Double(n + m - 1) * dp[n - 2][m] * f2) / Double(n - m)
                }
            }
        }
        return (p, dp)
    }

    /// WMM2025 地磁场分量（大地系 X 北向、Y 东向、Z 向下，单位 nT）。
    /// 与 Python _field 同式；极点附近 cosφ′≈0 时返回 nil（罗盘不在极点用，不编造）。
    static func field(latitude: Double, longitude: Double, year: Double, height: Double = 0) -> (x: Double, y: Double, z: Double)? {
        guard latitude.isFinite, longitude.isFinite, year.isFinite, height.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude),
              height > -wgs84A else { return nil }
        let phi = latitude * Double.pi / 180
        let lam = longitude * Double.pi / 180
        let dt = year - CompassWMMTable.epoch
        let sinPhi = sin(phi)
        let cosPhi = cos(phi)
        let e2 = wgs84F * (2 - wgs84F)
        let rc = wgs84A / sqrt(1 - e2 * sinPhi * sinPhi)
        let p = (rc + height) * cosPhi
        let z = ((1 - e2) * rc + height) * sinPhi
        let r = hypot(p, z)
        let sinPP = z / r
        let cosPP = p / r
        let phiP = atan2(z, p)
        if abs(cosPP) < 1e-9 {
            return nil
        }
        let (P, dP) = legendre(sinPhi: sinPP, cosPhi: cosPP)
        var gTable = [[Double]](repeating: [Double](repeating: 0.0, count: maxDegree + 1), count: maxDegree + 1)
        var hTable = [[Double]](repeating: [Double](repeating: 0.0, count: maxDegree + 1), count: maxDegree + 1)
        for c in CompassWMMTable.coeffs {
            gTable[c.n][c.m] = c.g + dt * c.gDot
            hTable[c.n][c.m] = c.h + dt * c.hDot
        }
        var xp = 0.0
        var yp = 0.0
        var zp = 0.0
        let ar = referenceRadius / r
        for n in 1...maxDegree {
            let arn = pow(ar, Double(n + 2))
            for m in 0...n {
                let g = gTable[n][m]
                let h = hTable[n][m]
                let gc = g * cos(Double(m) * lam) + h * sin(Double(m) * lam)
                let gs = g * sin(Double(m) * lam) - h * cos(Double(m) * lam)
                xp -= arn * gc * dP[n][m]
                zp -= arn * Double(n + 1) * gc * P[n][m]
                if m > 0 {
                    yp += arn * Double(m) * gs * P[n][m] / cosPP
                }
            }
        }
        let delta = phi - phiP
        let cd = cos(delta)
        let sd = sin(delta)
        let x = xp * cd + zp * sd
        let y = yp
        let zr = zp * cd - xp * sd
        return (x, y, zr)
    }

    /// 磁偏角与场量（度，东偏为正）；模型期外或极点返回 nil（不外推、不编造）。
    static func magneticField(latitude: Double, longitude: Double, year: Double) -> (declination: Double, inclination: Double, total: Double, horizontal: Double)? {
        if year < CompassWMMTable.epoch || year > CompassWMMTable.validUntil {
            return nil
        }
        guard let f = field(latitude: latitude, longitude: longitude, year: year) else {
            return nil
        }
        let x = f.x
        let y = f.y
        let z = f.z
        let horizontal = hypot(x, y)
        if horizontal < 1e-9 {
            return nil
        }
        let declination = atan2(y, x) * 180 / Double.pi
        let inclination = atan2(z, horizontal) * 180 / Double.pi
        let total = sqrt(x * x + y * y + z * z)
        return (declination, inclination, total, horizontal)
    }

    /// 磁偏角（度，东偏为正，西偏为负）；模型期外或极点返回 nil。
    static func declination(latitude: Double, longitude: Double, year: Double) -> Double? {
        guard let f = magneticField(latitude: latitude, longitude: longitude, year: year) else {
            return nil
        }
        return f.declination
    }

    /// 梁平默认坐标（30.654°N，107.770°E）的 WMM2025 磁偏角（度，东偏为正）。
    static func liangpingDeclination(year: Double) -> Double? {
        return declination(latitude: liangpingLat, longitude: liangpingLon, year: year)
    }
}

/// One result drives both the displayed bearing and its correction receipt.
enum CompassBearingResolver {
    struct Result {
        let trueNorth: Double
        let correction: Double
        let source: String
    }

    static func resolve(manual: Double?, magnetic: Double, deviceTrue: Double,
                        latitude: Double?, longitude: Double?, year: Double) -> Result? {
        guard magnetic.isFinite, (0..<360).contains(magnetic) else { return nil }
        if let manual {
            // Explicit invalid input must not silently fall back to device/WMM correction.
            guard manual.isFinite, (-180...180).contains(manual) else { return nil }
            return Result(trueNorth: CompassMath.normalize(magnetic + manual), correction: manual, source: "manual")
        }
        if deviceTrue.isFinite, (0..<360).contains(deviceTrue) {
            return Result(trueNorth: deviceTrue,
                          correction: CompassMath.shortestDiff(from: magnetic, to: deviceTrue), source: "device")
        }
        guard let latitude, let longitude,
              let correction = CompassDeclination.declination(latitude: latitude, longitude: longitude, year: year),
              correction.isFinite else { return nil }
        return Result(trueNorth: CompassMath.normalize(magnetic + correction), correction: correction, source: "wmm2025")
    }
}

// Keep the correction receipt tied to the entire sample batch.
enum CompassSampleReceipt {
    static func matches(_ receipt: (source: String, correction: Double),
                        current: CompassBearingResolver.Result?) -> Bool {
        guard let current, current.source == receipt.source,
              receipt.correction.isFinite, current.correction.isFinite,
              current.trueNorth.isFinite else { return false }
        // Device heading correction varies naturally with sensor noise; source is the stable contract.
        if receipt.source == "device" { return true }
        if receipt.source == "manual" { return current.correction == receipt.correction }
        return abs(current.correction - receipt.correction) <= 0.25
    }
}

// MARK: - 罗盘锁定（Codable，UserDefaults 持久化）

/// 一次罗盘锁定的全部信息。锁定只输出一个真北坐山度数：sitDegree = trueNorth（入盘只用真北）。
struct CompassLock: Codable, Equatable {
    var magnetic: Double
    var trueNorth: Double
    var declination: Double
    var declinationSource: String // device（设备真北）／wmm2025（WMM2025 现算）／manual（手动填入）
    var mountain: String
    var palace: String
    var accuracy: Double
    var tilt: Double
    var latitude: Double?
    var longitude: Double?
    var timestamp: Date
    var samples: Int
    var spread: Double

    /// 真北坐山度数（入盘只用它，与手动输入同度数走同一条 FengshuiEngine 路径）。
    var sitDegree: Double { trueNorth }

    /// 坐向（与 AnalysisView 同式：坐山＝锁定山，向山＝坐山＋12 山；坐宫／向宫取山中心度数所落之宫）。
    func sitFace() -> (sit: String, face: String, sitPalace: String, facePalace: String) {
        let idx = CompassMath.mountains.firstIndex(of: mountain) ?? 0
        let face = CompassMath.mountains[(idx + 12) % 24]
        let sitPalace = CompassMath.palace(for: Double(idx) * 15)
        let facePalace = CompassMath.palace(for: Double((idx + 12) % 24) * 15)
        return (mountain, face, sitPalace, facePalace)
    }

    /// 转成勘察案件的 HeadingReading（测点名固定为「大门外朝内」，AnalysisView 的
    /// sitReading 逻辑会直接取用，无需改 FengshuiEngine）。
    func headingReading(pointName: String = "大门外朝内") -> HeadingReading {
        return HeadingReading(
            pointName: pointName,
            magnetic: magnetic,
            trueNorth: trueNorth,
            mountain: mountain,
            palace: palace,
            latitude: latitude,
            longitude: longitude,
            headingAccuracy: accuracy,
            tiltDegrees: tilt,
            sampleSpread: spread)
    }

    /// 坐向中文（如「午山子向 · 坐离宫向坎宫」）。
    var sitFaceText: String {
        let sf = sitFace()
        return sf.sit + "山" + sf.face + "向 · 坐" + sf.sitPalace + "宫向" + sf.facePalace + "宫"
    }

    /// 磁偏角来源中文。
    var declinationSourceText: String {
        if declinationSource == "device" {
            return "设备真北（系统内建校正）"
        }
        if declinationSource == "manual" {
            return "手动填入"
        }
        if declinationSource == "wmm2025" {
            return "WMM2025 现算"
        }
        return "磁偏角来源未知"
    }
}

@MainActor
final class CompassLockStore: ObservableObject {
    @Published private(set) var lock: CompassLock?
    private let key = "compass.lock.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key) {
            if let decoded = try? JSONDecoder().decode(CompassLock.self, from: data) {
                lock = decoded
            }
        }
    }

    func setLock(_ value: CompassLock) {
        lock = value
        save()
    }

    func clear() {
        lock = nil
        UserDefaults.standard.removeObject(forKey: key)
    }

    private func save() {
        guard let lock else {
            return
        }
        if let data = try? JSONEncoder().encode(lock) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - 独立罗盘页（不依赖案件：测哪都行，锁定后带入堪舆／户型压盘）

struct CompassStandaloneView: View {
    @EnvironmentObject var location: LocationManager
    @EnvironmentObject var motion: MotionManager
    @EnvironmentObject var lockStore: CompassLockStore
    @EnvironmentObject var store: SurveyStore
    @State private var northMode = 0 // 0 真北，1 磁北
    @State private var manualDeclination = "" // 手动磁偏角（度，东偏为正），留空＝自动
    @State private var collecting = false
    @State private var trueSamples: [Double] = []
    @State private var magSamples: [Double] = []
    @State private var weakTrue: [Double] = []
    @State private var weakMag: [Double] = []
    @State private var collectTicks = 0
    @State private var sampleReceipt: (source: String, correction: Double)? = nil
    @State private var sampleLatitude: Double? = nil
    @State private var sampleLongitude: Double? = nil
    @State private var collectHint = ""
    @State private var collectTask: Task<Void, Never>? = nil
    @State private var justLocked = false
    @State private var pendingLock: CompassLock? = nil
    @State private var createdCaseName = ""
    // 第4批新增状态（只影响显示，不进采样／锁定／存储）。
    @State private var smoothedHeading: Double = -1 // 航向圆周平滑后的显示读数
    @State private var showBaguaLayer = true // 八卦内圈（八宫）
    @State private var showStemsBranchesLayer = true // 二十四山外圈（天干地支＋四维）
    @State private var dialScale: CGFloat = 1.0 // 盘面缩放 1.0–2.5
    @State private var scaleBase: CGFloat = 1.0
    @State private var manualRotation: Double = 0 // 手动旋转度数（不写回传感器航向）
    @State private var rotationBase: Double = 0
    @State private var showCalibrationGuide = false
    @State private var calibrationStep = 0

    private var manualDeclinationInvalid: Bool {
        CompassManualDeclinationInput.isInvalid(manualDeclination)
    }

    private var resolvedBearing: CompassBearingResolver.Result? {
        guard !manualDeclinationInvalid else { return nil }
        return CompassBearingResolver.resolve(
            manual: CompassManualDeclinationInput.value(manualDeclination), magnetic: location.magneticHeading,
            deviceTrue: location.trueHeading,
            latitude: location.currentLocation?.coordinate.latitude,
            longitude: location.currentLocation?.coordinate.longitude, year: currentYearDecimal())
    }

    private var declinationInfo: (value: Double, source: String) {
        guard let result = resolvedBearing else { return (0, "none") }
        return (result.correction, result.source)
    }

    private func currentYearDecimal() -> Double {
        let now = Date()
        let cal = Calendar(identifier: .gregorian)
        let y = cal.component(.year, from: now)
        let day = cal.ordinality(of: .day, in: .year, for: now) ?? 1
        return Double(y) + Double(day - 1) / 365.25
    }

    private var trueDisplay: Double { resolvedBearing?.trueNorth ?? -1 }

    private var displayHeading: Double {
        if northMode == 0 {
            return trueDisplay
        }
        return location.displayMagneticHeading
    }

    private var declinationText: String {
        let info = declinationInfo
        if info.source == "none" {
            return "磁偏角未知"
        }
        let src: String
        if info.source == "device" {
            src = "设备真北实测"
        } else if info.source == "manual" {
            src = "手动填入"
        } else {
            src = "WMM2025 现算"
        }
        return "磁偏角 " + String(format: "%+.1f°", info.value) + "（" + src + "）"
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // 盘面自适应：宽度取容器宽（上限 560），缩放改重绘尺寸（布局跟随，不裁切）。
                GeometryReader { geo in
                    let base = min(geo.size.width, 560)
                    dial(size: base * dialScale)
                        .frame(width: base * dialScale, height: base * dialScale)
                        .rotationEffect(.degrees(manualRotation))
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                        .gesture(TapGesture(count: 2).onEnded { resetDialView() })
                        .simultaneousGesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    dialScale = min(2.5, max(1.0, scaleBase * value))
                                }
                                .onEnded { _ in
                                    scaleBase = dialScale
                                }
                        )
                        .simultaneousGesture(
                            RotationGesture()
                                .onChanged { angle in
                                    manualRotation = CompassMath.normalize(rotationBase + angle.degrees)
                                }
                                .onEnded { _ in
                                    rotationBase = manualRotation
                                }
                        )
                }
                .frame(height: dialOuterHeight)
                .padding(.top, 8)
                layerRow
                if location.authDenied {
                    authDeniedCard
                }
                levelRow
                readoutCard
                northModeRow
                if (location.accuracyWarning != nil && !location.authDenied) || motion.fieldAbnormal {
                    calibrationCard
                }
                if showCalibrationGuide {
                    calibrationGuideCard
                }
                lockHintRow
                if let lock = lockStore.lock {
                    lockCard(lock)
                } else {
                    KyEmptyState(icon: "location.north.fill", title: "尚未锁定", message: "测法：手机端平、远离汽车钢筋电器；原地慢转半圈等读数稳定后再锁定。坐向以真北读数为准入盘，磁北读数留作互校。")
                }
                basisText
            }.padding()
        }
        .background(Ky.instBg)
        .preferredColorScheme(.dark)
        .navigationTitle("罗盘实测".scriptConverted)
        .onAppear {
            location.start()
            motion.start()
            smoothedHeading = displayHeading
        }
        .onChange(of: displayHeading) { _, newValue in
            smoothHeading(newValue)
        }
        .onDisappear {
            collectTask?.cancel()
            location.stop()
            motion.stop()
        }
        .safeAreaInset(edge: .bottom) {
            lockBottomBar
        }
    }

    // 水平仪：气泡进小圈（倾斜≤3°）才算放平（与案内 CompassView 同标准）。
    private var levelRow: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.5), lineWidth: 1.5).frame(width: 76, height: 76)
                Circle().stroke(Color.green.opacity(0.7), lineWidth: 1.5).frame(width: 26, height: 26)
                Circle().fill(motion.isLevelForCompass ? Color.green : Color.orange)
                    .frame(width: 18, height: 18)
                    .offset(x: bubbleOffset.0, y: bubbleOffset.1)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("水平仪：倾斜 \(String(format: "%.1f°", motion.flatTilt))".scriptConverted)
                    .font(.callout).fontWeight(.medium)
                Text(motion.isLevelForCompass ? "已放平，可以锁定".scriptConverted : "把手机平放，气泡稳进绿圈".scriptConverted)
                    .font(.caption)
                    .foregroundStyle(motion.isLevelForCompass ? .green : .orange)
                Text("倾斜时罗盘会漂，锁定只采放平时的读数并取平均。".scriptConverted)
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.accessibilityElement(children: .combine)
            .accessibilityLabel("水平仪，倾斜 \(String(format: "%.1f", motion.flatTilt)) 度，\(motion.isLevelForCompass ? "已放平，可以锁定" : "未放平，把手机平放")")
    }

    private var readoutCard: some View {
        VStack(spacing: 4) {
            let d = smoothedDisplayHeading
            Text(northMode == 0 ? "真北 \(CompassMath.format(d))".scriptConverted : "磁北 \(CompassMath.format(d))".scriptConverted)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .accessibilityLabel(northMode == 0 ? "真北读数" : "磁北读数")
                .accessibilityValue(d >= 0 ? "\(CompassMath.format(d))，\(CompassMath.mountain(for: d))山，\(CompassMath.palace(for: d))宫" : "等待罗盘")
                .accessibilityIdentifier("compass.reading")
            Text((d >= 0 ? "\(CompassMath.mountain(for: d))山 · \(CompassMath.palace(for: d))宫" : "等待罗盘…").scriptConverted)
                .font(.headline).foregroundStyle(.secondary)
            Text("磁北 \(CompassMath.format(location.displayMagneticHeading)) · \(declinationText)".scriptConverted)
                .font(.caption).foregroundStyle(.secondary)
            if northMode == 0 && location.trueHeading < 0 && location.magneticHeading >= 0 {
                Text("系统真北未就绪：当前真北为磁北＋磁偏角推算值".scriptConverted)
                    .font(.caption).foregroundStyle(.orange)
            }
            if northMode == 1 {
                Text("磁北模式仅供互校：入盘一律用真北坐山度数".scriptConverted)
                    .font(.caption).foregroundStyle(.orange)
            }
            Text("定位：\(location.coordinateText)").font(.caption).foregroundStyle(.secondary)
            if let warn = location.accuracyWarning {
                Text(warn.scriptConverted).font(.caption).foregroundStyle(.orange).multilineTextAlignment(.center)
            }
            if motion.fieldMicroTesla >= 0 {
                Text("磁场强度 \(String(format: "%.0f", motion.fieldMicroTesla)) 微特（地磁场正常 25–65）\(motion.fieldAbnormal ? "：异常，附近有磁干扰" : "")".scriptConverted)
                    .font(.caption)
                    .foregroundStyle(motion.fieldAbnormal ? .red : .secondary)
            }
            Divider()
            // 真北／磁北切换放读数卡内（读数附近）。
            KyFilterBar(options: [("真北", nil), ("磁北", nil)], selectedIndex: $northMode)
            Button("校准三步引导".scriptConverted) {
                calibrationStep = 0
                showCalibrationGuide = true
            }
            .font(.caption)
            .foregroundStyle(Ky.instGold)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .kyGlass(corner: 16)
    }

    private var northModeRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("手动磁偏角（度，东偏为正）".scriptConverted).font(.caption).foregroundStyle(.secondary)
                TextField("留空＝自动", text: $manualDeclination)
                    .accessibilityLabel("手动磁偏角，度，东偏为正")
                    .accessibilityHint("留空使用自动校正")
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 110)
            }
            if manualDeclinationInvalid {
                Text("手动磁偏角无效：请输入 −180° 至 180° 的数字，或清空以使用自动校正。".scriptConverted)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .accessibilityIdentifier("compassManualDeclinationError")
            }
            Text("真北＝磁北＋磁偏角（东偏为正，西偏为负）；梁平 2026 年约 −3.3°（西偏）。".scriptConverted)
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    // 定位被拒专属提示卡：仅 authDenied 时显示；原因＋仍可用功能＋设置入口。
    private var authDeniedCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("定位未授权".scriptConverted)
                .font(.headline)
            Text("定位未授权，罗盘无法读取实时朝向。".scriptConverted)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("仍可使用：手动填入磁偏角、查看已锁定记录、二十四山对照、校准指引。".scriptConverted)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("去设置开启定位".scriptConverted) {
                openLocationSettings()
            }
            .buttonStyle(KyPrimaryButton())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .kyGlass(corner: 16)
    }

    // 照抄 KanyuApp.swift 里 openCameraSettings() 的写法：打开系统设置。
    private func openLocationSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private var calibrationCard: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("精度自检（校准好后可达 ±5° 左右）".scriptConverted).font(.caption).fontWeight(.semibold)
            Text("1. 摘掉磁吸手机壳、磁吸支架（能让读数偏几十度）\n2. 离汽车、钢筋、电器 2 米以上\n3. 手腕画 8 字三圈校准\n4. 设置 → 隐私与安全性 → 定位服务 → 系统服务：打开「指南针校准」和「运动校准与距离」".scriptConverted)
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .kyGlass(corner: 12)
    }

    // 锁定按钮已移到底部安全区（safeAreaInset）；此处只留采样提示与测法说明。
    private var lockHintRow: some View {
        VStack(spacing: 8) {
            if !collectHint.isEmpty {
                Text(collectHint.scriptConverted).font(.caption).foregroundStyle(.secondary)
                    .accessibilityLabel("锁定采样状态").accessibilityValue(collectHint)
                    .accessibilityIdentifier("compass.collectHint")
            }
            Text("测法：手机端平、远离汽车钢筋电器；原地慢转半圈等读数稳定后再锁定。坐向以真北读数为准入盘，磁北读数留作互校。".scriptConverted)
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func lockCard(_ lock: CompassLock) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("已锁定".scriptConverted).font(.headline).accessibilityAddTraits(.isHeader)
                    .accessibilityLabel("已锁定，\(lock.sitFaceText)，真北 \(CompassMath.format(lock.trueNorth))，\(lock.mountain)山")
                Spacer()
                Text(lock.sitFaceText).font(.subheadline).foregroundStyle(.secondary)
            }
            let fmt = Self.lockDateFormatter
            VStack(alignment: .leading, spacing: 3) {
                Text("真北 \(CompassMath.format(lock.trueNorth)) \(lock.mountain)山 · 磁北 \(CompassMath.format(lock.magnetic))".scriptConverted)
                    .font(.subheadline)
                Text("磁偏角 \(String(format: "%+.1f°", lock.declination))（\(lock.declinationSourceText)）".scriptConverted)
                    .font(.caption).foregroundStyle(.secondary)
                Text("精度 ±\(Int(lock.accuracy))° · 倾斜 \(String(format: "%.1f°", lock.tilt)) · \(lock.samples) 次采样平均 · 集中度 \(String(format: "%.2f", lock.spread))".scriptConverted)
                    .font(.caption).foregroundStyle(.secondary)
                    .accessibilityLabel("锁定精度正负 \(Int(lock.accuracy)) 度，倾斜 \(String(format: "%.1f", lock.tilt)) 度，\(lock.samples) 次采样平均，集中度 \(String(format: "%.2f", lock.spread))")
                Text("锁定时间 \(fmt.string(from: lock.timestamp))")
                    .font(.caption).foregroundStyle(.secondary)
                // 稳定性分析：只展示已有 samples＋spread，不新增存储。
                VStack(alignment: .leading, spacing: 3) {
                    Text("稳定性分析".scriptConverted).font(.caption).fontWeight(.semibold)
                    Text("采样 \(lock.samples) 次 · 集中度 \(String(format: "%.2f", lock.spread))（越接近 1 越稳）".scriptConverted)
                        .font(.caption).foregroundStyle(.secondary)
                    Text(stabilityVerdict(for: lock).scriptConverted)
                        .font(.caption)
                        .foregroundStyle(stabilityColor(for: lock))
                }
            }
            HStack(spacing: 10) {
                Button("新建勘察（用锁定坐向）".scriptConverted) {
                    createCaseFromLock()
                }
                .buttonStyle(.borderedProminent)
                NavigationLink {
                    FloorPlanOverlayView()
                } label: {
                    Text("带入户型压盘器".scriptConverted)
                }
                .buttonStyle(.bordered)
            }
            if !createdCaseName.isEmpty {
                Text("已新建勘察「".scriptConverted + createdCaseName + "」：坐向已预填「大门外朝内」，进案件点「分析」即见罗盘定盘。".scriptConverted)
                    .font(.caption).foregroundStyle(.secondary)
            }
            Button("清除锁定".scriptConverted) {
                lockStore.clear()
                createdCaseName = ""
            }
            .font(.caption).foregroundStyle(.red)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .kyGlass(corner: 16)
    }

    // Build 660：静态复用，避免罗盘页高频重绘时每次新建 DateFormatter（格式/时区口径不变）
    private static let lockDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.timeZone = TimeZone(secondsFromGMT: 8 * 3600)
        return f
    }()

    private var basisText: some View {
        Text("依据与金标准：磁偏角按 WMM2025（NOAA NCEI＋英国地质调查局，Chulliat et al. 2025，doi:10.25923/prbcs316）现算，优先取设备真北（系统内建校正），无真北时按定位经纬度现算；梁平默认 30.654°N、107.770°E。二十四山与 FengshuiEngine 同口径（子起顺时针，每山 15°，＋7.5° 偏置，0°＝子山正北）；坐山度数＝罗盘「大门外朝内」真北读数，向山＝坐山＋12 山。金标准见 Web test_compass.py（NOAA §1.5 数值例逐项对拍，284 断言全过）与 test_compass_swift_table.py（Swift 系数表逐项对拍）。传感器精度约 ±5°（校准良好时）；远离磁铁／金属，出现校准提示时按系统提示画 8 字。".scriptConverted)
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    private var bubbleOffset: (Double, Double) {
        let dx = min(1, max(-1, motion.bubbleX / 0.25)) * 27
        let dy = min(1, max(-1, -motion.bubbleY / 0.25)) * 27
        return (dx, dy)
    }

    // 采样循环用 Task 驱动（与案内 CompassView 同门控：精度 ±20° 以内才算正式样本；
    // ±20–35° 只进备选桶；磁场异常／未放平／精度更差不采；8 次满即锁，超时 4 次以上亦锁）。
    private func startCollect() {
        collecting = true
        pendingLock = nil
        trueSamples = []
        magSamples = []
        weakTrue = []
        weakMag = []
        collectTicks = 0
        sampleReceipt = nil
        sampleLatitude = nil
        sampleLongitude = nil
        collectHint = "采样中：把气泡稳在绿圈里…"
        collectTask?.cancel()
        collectTask = Task { @MainActor in
            while collecting && trueSamples.count < 8 && collectTicks < 90 {
                let acc = location.headingAccuracy
                // A lock must not combine bearings measured under different correction rules.
                if let receipt = sampleReceipt,
                   !CompassSampleReceipt.matches(receipt, current: resolvedBearing) {
                    collecting = false
                    collectHint = "采样期间磁偏角来源或校正值变化，已取消锁定；请重新采样。"
                    return
                }
                if motion.fieldAbnormal {
                    collectHint = "磁场异常（\(String(format: "%.0f", motion.fieldMicroTesla)) 微特）：附近有磁干扰，换个位置再测"
                } else if !motion.isLevelForCompass {
                    collectHint = "没放平，不采样：把气泡稳进绿圈（当前倾斜 \(String(format: "%.1f°", motion.flatTilt))）"
                } else if trueDisplay >= 0 && acc >= 0 {
                    if acc <= 20 {
                        appendSample(&trueSamples, &magSamples)
                        collectHint = "采样中：已采 \(trueSamples.count)/8（精度 ±\(Int(acc))°），保持放平…"
                    } else if acc <= 35 {
                        appendSample(&weakTrue, &weakMag)
                        collectHint = "当前精度差（±\(Int(acc))°），只作备选采样：先按上方自检校准一遍…"
                    } else {
                        collectHint = "精度太低（±\(Int(acc))°）不采样：按上方自检做一遍再测"
                    }
                }
                if trueSamples.count >= 8 {
                    finishCollect()
                    return
                }
                collectTicks += 1
                try? await Task.sleep(nanoseconds: 150_000_000)
            }
            if collecting {
                if trueSamples.count >= 4 {
                    finishCollect()
                } else if weakTrue.count >= 4 {
                    trueSamples = weakTrue
                    magSamples = weakMag
                    finishCollect(lowAccuracy: true)
                } else {
                    collecting = false
                    collectHint = "这次没采够：按上方精度自检做一遍，换个位置再测。"
                }
            }
        }
    }

    // 尖峰剔除：与已采样本圆周均值偏差 >15° 的读数丢弃（防干扰毛刺污染平均）。
    private func appendSample(_ t: inout [Double], _ m: inout [Double]) {
        guard let bearing = resolvedBearing else { return }
        if t.count >= 3 {
            let (mean, _) = CompassMath.circularMean(t)
            if abs(CompassMath.shortestDiff(from: mean, to: trueDisplay)) > 15 {
                return
            }
        }
        if sampleReceipt == nil {
            sampleReceipt = (bearing.source, bearing.correction)
            sampleLatitude = location.currentLocation?.coordinate.latitude
            sampleLongitude = location.currentLocation?.coordinate.longitude
        }
        t.append(bearing.trueNorth)
        m.append(location.displayMagneticHeading)
    }

    private func finishCollect(lowAccuracy: Bool = false) {
        collecting = false
        let (meanT, r) = CompassMath.circularMean(trueSamples)
        let (meanM, _) = CompassMath.circularMean(magSamples)
        if meanT < 0 {
            collectHint = "读数无效，请重试"
            return
        }
        guard let receipt = sampleReceipt,
              CompassSampleReceipt.matches(receipt, current: resolvedBearing), meanM >= 0 else {
            collectHint = "采样校正条件已变化，本次未锁定；请重新采样。"
            return
        }
        // Store the effective correction of the averaged bearings, not the final live reading.
        let info = (value: CompassMath.shortestDiff(from: meanM, to: meanT), source: receipt.source)
        let lock = CompassLock(
            magnetic: meanM,
            trueNorth: meanT,
            declination: info.value,
            declinationSource: info.source,
            mountain: CompassMath.mountain(for: meanT),
            palace: CompassMath.palace(for: meanT),
            accuracy: location.headingAccuracy,
            tilt: motion.flatTilt,
            latitude: sampleLatitude,
            longitude: sampleLongitude,
            timestamp: Date(),
            samples: trueSamples.count,
            spread: r)
        let gateFailed = r < 0.85 || (lowAccuracy && r < 0.90)
        if gateFailed {
            pendingLock = lock
            collectHint = "未锁定：采样集中度 \(String(format: "%.2f", r)) 偏低\(lowAccuracy ? "（且为低精度备选样本）" : "")，读数四散、坐山可能不准。建议远离钢筋电器、画 8 字校准后重测；确认要用可点下方「仍要锁定」。"
            return
        }
        lockStore.setLock(lock)
        justLocked = true
        KyV6.impact(.light)
        collectHint = lowAccuracy
            ? "已锁定（低精度备选样本 \(trueSamples.count) 次平均，精度 ±\(Int(location.headingAccuracy))°，已标注；能重测尽量重测）"
            : "已锁定：\(trueSamples.count) 次采样平均，集中度 \(String(format: "%.2f", r))（越接近 1 越稳）"
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { justLocked = false }
    }

    // 新建勘察案件并预填一条「大门外朝内」读数：AnalysisView 的 sitReading 逻辑会直接取用。
    private func createCaseFromLock() {
        guard let lock = lockStore.lock else {
            return
        }
        let sf = lock.sitFace()
        let sc = SurveyCase(name: "罗盘锁定 " + sf.sit + "山" + sf.face + "向", type: .yangzhai)
        store.addCase(sc)
        if let idx = store.cases.firstIndex(where: { $0.surveyCase.id == sc.id }) {
            var cd = store.cases[idx]
            cd.headings.append(lock.headingReading())
            store.update(cd)
        }
        createdCaseName = sc.name
    }

    // 仪器盘面（墨金恒深）：Canvas 金线刻度环＋二十四山（金）＋八宫（内圈）＋定盘针；
    // 与案内 CompassView 同画法，盘面随平滑后的显示读数实时旋转；尺寸自适应（上限 560）。
    // 二十四山外圈＝天干地支＋四维，八宫内圈＝八卦；两图层开关只影响显示。
    private func dial(size: CGFloat) -> some View {
        let half = size / 2
        let mountainR = size * 97 / 260
        let palaceR = size * 62 / 260
        let overlayR = size * 248 / 260
        let heading = smoothedDisplayHeading
        return ZStack {
            Canvas { ctx, canvasSize in
                let c = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let r = canvasSize.width / 2 - 6
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                           with: .color(Ky.instGold.opacity(0.55)), lineWidth: 1.5)
                let rIn = r - size * 34 / 260
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rIn, y: c.y - rIn, width: 2 * rIn, height: 2 * rIn)),
                           with: .color(Ky.instGold.opacity(0.25)), lineWidth: 1)
                for i in 0..<72 {
                    let a = Double(i) * 5 * Double.pi / 180
                    let isLong = i % 3 == 0
                    let r1 = r - (isLong ? size * 11 / 260 : size * 6 / 260)
                    var p = Path()
                    p.move(to: CGPoint(x: c.x + r * sin(a), y: c.y - r * cos(a)))
                    p.addLine(to: CGPoint(x: c.x + r1 * sin(a), y: c.y - r1 * cos(a)))
                    ctx.stroke(p, with: .color(Ky.instGold.opacity(isLong ? 0.9 : 0.35)), lineWidth: isLong ? 1.4 : 1)
                }
            }
            if showStemsBranchesLayer {
                ForEach(0..<24, id: \.self) { i in
                    let bearing = Double(i) * 15
                    let ang = (bearing - heading) * Double.pi / 180
                    Text(CompassMath.mountains[i].scriptConverted)
                        .font(.system(size: 11, weight: .semibold)) // 663保留：表盘刻度字，与半径几何绑定
                        .foregroundStyle(i == 0 ? Ky.instCinnabar : Ky.instGold)
                        .position(x: half + mountainR * sin(ang), y: half - mountainR * cos(ang))
                }
            }
            if showBaguaLayer {
                ForEach(0..<8, id: \.self) { i in
                    let bearing = Double(i) * 45
                    let ang = (bearing - heading) * Double.pi / 180
                    Text(CompassMath.palaces[i].scriptConverted)
                        .font(i % 2 == 0 ? .headline : .subheadline)
                        .foregroundStyle(i == 0 ? Ky.instCinnabar : Ky.instInk)
                        .position(x: half + palaceR * sin(ang), y: half - palaceR * cos(ang))
                }
            }
            Image(systemName: "arrowtriangle.up.fill")
                .font(.system(size: 17)).foregroundStyle(Ky.instGold) // 663保留：定盘针几何，与offset绑定
                .offset(y: -size * 26 / 260)
            Circle().fill(Ky.instCinnabar).frame(width: 7, height: 7).offset(y: size * 24 / 260)
            Circle().fill(Ky.instGold).frame(width: 9, height: 9)
            if heading < 0 {
                Circle()
                    .fill(Color.black.opacity(0.45))
                    .frame(width: overlayR, height: overlayR)
                Text("等待罗盘…".scriptConverted)
                    .font(.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - 第4批新增（UI 2.1 罗盘）：图层开关／缩放旋转／平滑／校准引导／稳定性展示

    // 盘面外框高＝自适应边长 × 缩放（GeometryReader 在 ScrollView 里须显式定高）。
    private var dialOuterHeight: CGFloat {
        min(UIScreen.main.bounds.width - 32, 560) * dialScale
    }

    // 图层开关行：二十四山（天干地支＋四维）／八卦（八宫内圈），只影响显示。
    private var layerRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                layerChip(title: "二十四山", selected: showStemsBranchesLayer) {
                    showStemsBranchesLayer.toggle()
                }
                layerChip(title: "八卦", selected: showBaguaLayer) {
                    showBaguaLayer.toggle()
                }
                Spacer()
                Button("复位视图".scriptConverted) {
                    resetDialView()
                }
                .font(.caption)
                .foregroundStyle(Ky.instGold)
            }
            Text("图层开关只影响显示，不改变计算结果；双指缩放 1.0–2.5 倍，双击复位，旋转手势手动转盘（不写回传感器航向）。".scriptConverted)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func layerChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title.scriptConverted)
                .font(.caption)
                .fontWeight(.semibold)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? Ky.instGold : Color.clear)
                .foregroundStyle(selected ? Ky.instInk : Ky.instGold)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Ky.instGold, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func resetDialView() {
        dialScale = 1.0
        scaleBase = 1.0
        manualRotation = 0
        rotationBase = 0
    }

    // 航向圆周平滑（atan2 平均）：只平滑显示读数，不进采样与锁定。
    private var smoothedDisplayHeading: Double {
        smoothedHeading >= 0 ? smoothedHeading : displayHeading
    }

    private func smoothHeading(_ newValue: Double) {
        guard newValue >= 0 else {
            smoothedHeading = -1
            return
        }
        if smoothedHeading < 0 {
            smoothedHeading = newValue
            return
        }
        let w = 0.35
        let s = sin(smoothedHeading * Double.pi / 180) * (1 - w) + sin(newValue * Double.pi / 180) * w
        let c = cos(smoothedHeading * Double.pi / 180) * (1 - w) + cos(newValue * Double.pi / 180) * w
        smoothedHeading = CompassMath.normalize(atan2(s, c) * 180 / Double.pi)
    }

    // 锁定按钮（底部安全区）：采样进度＋实时集中度反馈。
    private var lockBottomBar: some View {
        VStack(spacing: 6) {
            if collecting {
                ProgressView(value: Double(trueSamples.count), total: 8)
                    .accessibilityLabel("锁定采样进度")
                    .accessibilityValue("已采 \(trueSamples.count) 次，共 8 次，集中度 \(samplingSpreadText)")
                    .accessibilityIdentifier("compass.samplingProgress")
                Text("采样 \(trueSamples.count)/8 · 集中度 \(samplingSpreadText)".scriptConverted)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Button {
                if !collecting {
                    startCollect()
                }
            } label: {
                Text(justLocked ? "✓ 已锁定".scriptConverted : (collecting ? "采样中…（\(trueSamples.count)/8）".scriptConverted : "锁定当前度数／山向（放平自动采样）".scriptConverted))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(KyPrimaryButton())
            .disabled(collecting)
            .accessibilityLabel(justLocked ? "已锁定" : (collecting ? "采样中，已采 \(trueSamples.count) 次，共 8 次" : "锁定当前度数和山向"))
            .accessibilityHint(collecting ? "保持放平，采样完成自动锁定" : "放平后自动采样 8 次取平均，只输出真北坐山度数")
            .accessibilityIdentifier("compass.lock")
            if let pending = pendingLock, !collecting {
                Button {
                    lockStore.setLock(pending)
                    pendingLock = nil
                    justLocked = true
                    KyV6.impact(.light)
                    collectHint = "已按你的确认锁定（集中度 \(String(format: "%.2f", pending.spread))，质量不达标已标注；能重测尽量重测）"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { justLocked = false }
                } label: {
                    Text("仍要锁定（质量不达标，我确认）".scriptConverted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .accessibilityHint("采样集中度偏低，质量不达标已标注，确认后仍锁定")
                .accessibilityIdentifier("compass.forceLock")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Ky.instBg)
    }

    private var samplingSpreadText: String {
        if trueSamples.count >= 2 {
            let (_, r) = CompassMath.circularMean(trueSamples)
            return String(format: "%.2f", r)
        }
        return "—"
    }

    // 校准三步引导（纯 UI 流程，不动传感器逻辑）。
    private var calibrationSteps: [(title: String, body: String)] {
        [
            ("远离干扰", "摘掉磁吸手机壳、磁吸支架，离汽车、钢筋、电器 2 米以上。"),
            ("画 8 字校准", "手腕画 8 字三圈；并确认设置 → 隐私与安全性 → 定位服务 → 系统服务里打开「指南针校准」和「运动校准与距离」。"),
            ("放平慢转", "手机放平，气泡进绿圈，原地慢转半圈，等读数稳定后再锁定。")
        ]
    }

    private var calibrationLiveAccuracyText: String {
        let acc = location.headingAccuracy >= 0 ? "±\(Int(location.headingAccuracy))°" : "未就绪"
        return "当前精度：" + acc + "（校准好后约 ±5°）"
    }

    private var calibrationGuideCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("校准三步引导".scriptConverted)
                .font(.headline)
            ForEach(0..<3, id: \.self) { i in
                HStack(alignment: .top, spacing: 8) {
                    Text(calibrationStep > i ? "✓" : "\(i + 1)")
                        .font(.callout)
                        .fontWeight(.bold)
                        .foregroundStyle(calibrationStep > i ? Color.green : Ky.instGold)
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(calibrationSteps[i].title.scriptConverted)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text(calibrationSteps[i].body.scriptConverted)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if i == 2 {
                            Text(calibrationLiveAccuracyText.scriptConverted)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .opacity(calibrationStep >= i ? 1 : 0.45)
            }
            HStack(spacing: 10) {
                if calibrationStep < 2 {
                    Button("下一步".scriptConverted) {
                        calibrationStep += 1
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("完成校准".scriptConverted) {
                        showCalibrationGuide = false
                        calibrationStep = 0
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button("取消".scriptConverted) {
                    showCalibrationGuide = false
                    calibrationStep = 0
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .kyGlass(corner: 16)
    }

    // 锁定记录稳定性分析（只展示已有 samples＋spread，不新增存储）。
    private func stabilityVerdict(for lock: CompassLock) -> String {
        if lock.samples < 4 {
            return "采样偏少（<4 次）：结论仅供参考，建议重测。"
        }
        if lock.spread >= 0.95 {
            return "很稳：多次采样高度一致，可直接入盘。"
        }
        if lock.spread >= 0.90 {
            return "较稳：采样基本一致，入盘可用；条件允许可再测一次互校。"
        }
        return "不太稳：集中度偏低，建议换个位置重测。"
    }

    private func stabilityColor(for lock: CompassLock) -> Color {
        if lock.samples < 4 || lock.spread < 0.90 {
            return Color.orange
        }
        return Color.green
    }
}
