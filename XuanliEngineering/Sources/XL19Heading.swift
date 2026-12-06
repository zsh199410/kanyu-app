import SwiftUI
import CoreLocation

@MainActor final class XL19HeadingService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var magnetic: Double?
    @Published private(set) var trueNorth: Double?
    @Published private(set) var accuracy: Double?
    @Published private(set) var status = "未启动传感器"
    @Published private(set) var updated: Date?
    private let manager = CLLocationManager()
    private var running = false
    private var wantsTrueNorth = false
    override init() {
        super.init()
        manager.delegate = self
        manager.headingOrientation = .portrait
        manager.headingFilter = 1
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    func start() {
        guard CLLocationManager.headingAvailable() else { status = "当前设备无可用方向传感器"; return }
        guard !running else { return }
        running = true; status = "等待真实方向读数"; manager.startUpdatingHeading()
        if wantsTrueNorth { enableTrueNorth() }
    }
    func stop() {
        running = false; manager.stopUpdatingHeading(); manager.stopUpdatingLocation()
        magnetic = nil; trueNorth = nil; accuracy = nil; updated = nil; status = "传感器已停止"
    }
    func setTrueNorth(_ enabled: Bool) {
        wantsTrueNorth = enabled
        if enabled { enableTrueNorth() }
        else {
            manager.stopUpdatingLocation()
            trueNorth = nil
            if running { status = "真北已关闭，等待磁北读数" }
        }
    }
    private func enableTrueNorth() {
        guard running else { return }
        wantsTrueNorth = true
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.startUpdatingLocation()
        case .restricted, .denied: status = "定位未授权，继续使用磁北"
        @unknown default: status = "定位状态未知"
        }
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in guard let self, self.running, self.wantsTrueNorth else { return }; self.enableTrueNorth() }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        let mag = heading.magneticHeading, north = heading.trueHeading, acc = heading.headingAccuracy, ts = heading.timestamp
        Task { @MainActor [weak self] in
            guard let self, self.running else { return }
            guard acc.isFinite, acc >= 0, mag.isFinite, (0..<360).contains(mag), abs(ts.timeIntervalSinceNow) < 10 else {
                self.magnetic = nil; self.trueNorth = nil; self.accuracy = nil; self.updated = nil
                self.status = "方向读数不可靠，请远离金属及磁场"
                return
            }
            self.magnetic = mag; self.accuracy = acc; self.updated = ts
            self.trueNorth = self.wantsTrueNorth && north.isFinite && (0..<360).contains(north) ? north : nil
            self.status = acc > 25 ? "精度较低，请按系统提示校准" : "已收到传感器方向读数"
        }
    }
    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in self?.status = "传感器或定位暂不可用" }
    }
}
struct XL19HeadingView: View {
    let active: Bool
    var applyTrueHeading:((Double)->Void)? = nil
    @StateObject private var sensor = XL19HeadingService()
    @Environment(\.scenePhase) private var phase
    @State private var trueMode = false
    var body: some View {
        XL14Glass(page: .fengshui) {
            VStack(spacing: 12) {
                Text("实测方向").font(.headline)
                Toggle("使用真北（需定位授权）", isOn: $trueMode)
                    .onChange(of: trueMode) { _, value in sensor.setTrueNorth(value) }
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let fresh = sensor.updated.map { abs(context.date.timeIntervalSince($0)) < 10 } ?? false
                    let heading = fresh ? (trueMode ? sensor.trueNorth : sensor.magnetic) : nil
                    if let heading {
                        XL22MountainDial(degrees:heading).frame(maxWidth:260)
                        Text(heading, format: .number.precision(.fractionLength(1))) + Text("°")
                        Text(CompassMath.mountain(for:heading)+"山 · "+(trueMode ? "真北":"磁北")).font(.caption)
                        if trueMode,let apply=applyTrueHeading,let accuracy=sensor.accuracy,accuracy<=25 {
                            Button("将真北读数填入坐山"){ 
                                guard let stamp=sensor.updated,abs(stamp.timeIntervalSinceNow)<10,
                                      let north=sensor.trueNorth,let acc=sensor.accuracy,acc>=0,acc<=25 else{return}
                                apply(north)
                            }.accessibilityIdentifier("xl22.kanyu.sensor.apply")
                        }
                    } else {
                        XL19NativeDial(heading:nil).aspectRatio(1,contentMode:.fit).frame(maxWidth:260)
                        Text("暂无有效方向")
                    }
                }
                if let accuracy = sensor.accuracy { Text("估计精度 ±\(accuracy, format: .number.precision(.fractionLength(1)))°").font(.caption) }
                Text(sensor.status).font(.caption)
                Text("CoreLocation 实测；真北读数须新鲜且估计精度≤25°才能手动填入。填入后仍须确认坐山朝向与重新排盘。").font(.footnote)
            }.frame(maxWidth: .infinity)
        }.onAppear { sync() }.onDisappear { sensor.stop() }
         .onChange(of: active) { _, _ in sync() }
         .onChange(of: phase) { _, _ in sync() }
    }
    private func sync() { if active && phase == .active { sensor.start() } else { sensor.stop() } }
}
private struct XL19NativeDial: View {
    let heading: Double?
    var body: some View {
        ZStack {
            Circle().strokeBorder(XL14Palette.gold, lineWidth: 2)
            ForEach(0..<72) { i in
                GeometryReader { g in
                    Rectangle().fill(XL14Palette.gold).frame(width: i % 6 == 0 ? 2 : 1, height: i % 6 == 0 ? 11 : 5)
                        .position(x: g.size.width/2,y: 8)
                }.rotationEffect(.degrees(Double(i)*5))
            }
            VStack { Text("北"); Spacer(); Text("南") }.padding(22)
            HStack { Text("西"); Spacer(); Text("东") }.padding(22)
            if let heading { Image(systemName: "location.north.fill").font(.system(size: 70)).foregroundStyle(XL14Palette.red).rotationEffect(.degrees(heading)) }
        }.accessibilityLabel(heading.map { "方向 \($0) 度" } ?? "方向暂无数据")
    }
}
