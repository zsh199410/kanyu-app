import Foundation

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

