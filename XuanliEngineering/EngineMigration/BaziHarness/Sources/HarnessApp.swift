import SwiftUI

@main struct XLBaziHarnessApp: App {
    var body: some Scene { WindowGroup { XL20BaziInput() } }
}
struct XL20BaziInput: View {
    @State private var birth = Date()
    @State private var gender = "M"
    @State private var useLongitude = false
    @State private var longitude = ""
    @State private var chart: BaziChart?
    @State private var issue: String?
    private let china = TimeZone(secondsFromGMT: 8*3600)!
    var body: some View {
        NavigationStack {
            Form {
                Section("真实排盘输入 · 北京时间") {
                    DatePicker("出生钟表时间", selection: $birth, displayedComponents: [.date,.hourAndMinute]).environment(\.timeZone, china)
                    Picker("性别（沿用旧引擎口径）", selection: $gender) { Text("男").tag("M"); Text("女").tag("F") }
                    Toggle("使用经度校正真太阳时", isOn: $useLongitude)
                    if useLongitude { TextField("东经为正，西经为负", text: $longitude).keyboardType(.numbersAndPunctuation) }
                    Button("计算真实命盘") { calculate() }
                    if let issue { Text(issue).foregroundStyle(.red) }
                }
                if let chart {
                    Section("旧版确定性引擎计算结果") {
                        ForEach(0..<4,id:\.self) { i in
                            VStack(alignment:.leading,spacing:5) {
                                Text(["年柱","月柱","日柱","时柱"][i]+" · "+chart.pillars[i]).font(.title2)
                                Text(chart.stemShiShen[i]+" · "+chart.naYin[i]+" · "+chart.diShi[i])
                                Text("藏干 "+chart.hideGan[i].joined(separator:"、")).font(.caption)
                            }
                        }
                        Text("日主 "+chart.rizhu+" · 旬空 "+chart.xunKong)
                        Text(chart.lunarText)
                        Text(chart.qiyunDirection+" · 起运 "+chart.qiyunDate)
                        Text("大运 "+chart.dayunGanZhi.prefix(4).joined(separator:"、"))
                        ForEach(0..<5,id:\.self) { i in
                            VStack(alignment:.leading) {
                                Text(["木","火","土","金","水"][i]+" "+String(format:"%.2f%%",chart.wuxingPercents[i]))
                                ProgressView(value:chart.wuxingPercents[i],total:100)
                            }
                        }
                    }
                } else {
                    Section { Text("尚未计算；不提供示例命盘。").foregroundStyle(.secondary) }
                }
                Section { Text("独立迁移验证目标，不是正式五页。传统文化解释不是科学预测。").font(.footnote) }
            }.navigationTitle("八字 · 等价迁移验证")
            .onChange(of: birth) { _ in chart = nil }
            .onChange(of: gender) { _ in chart = nil }
            .onChange(of: longitude) { _ in chart = nil }
            .onChange(of: useLongitude) { _ in chart = nil }
        }
    }
    @MainActor private func calculate() {
        chart = nil; issue = nil
        var cal = Calendar(identifier:.gregorian); cal.timeZone = china
        let year = cal.component(.year,from:birth)
        guard (1901...2098).contains(year) else { issue = "验证范围为1901—2098年"; return }
        var lon: Double?
        if useLongitude {
            guard let value = Double(longitude),value.isFinite,(-180...180).contains(value) else { issue = "请输入有效经度"; return }
            lon = value
        }
        chart = BaziEngine.paipan(clock:birth,gender:gender,longitude:lon)
    }
}
