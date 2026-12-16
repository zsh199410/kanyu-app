import SwiftUI
import UIKit

/// 658 性能证据呈现 + 对比度审计（只读）。
/// 数据来自 KyPerf 内存环形缓冲：只含打点名、耗时、计数、时刻，
/// 无姓名/生辰/检索词/标题，不落盘、不上传，退出 App 即清。
@MainActor
struct KyPerfPanelView: View {
    @State private var records: [KyPerf.Record] = []
    @Environment(\.colorScheme) private var scheme

    /// WCAG 相对亮度对比度（纯函数可测）：入参为 sRGB 分量 0...1。
    nonisolated static func contrastRatio(fg: (Double, Double, Double),
                                          bg: (Double, Double, Double)) -> Double {
        func luminance(_ c: (Double, Double, Double)) -> Double {
            func lin(_ v: Double) -> Double {
                v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * lin(c.0) + 0.7152 * lin(c.1) + 0.0722 * lin(c.2)
        }
        let l1 = luminance(fg), l2 = luminance(bg)
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    }

    private func rgb(_ color: Color) -> (Double, Double, Double)? {
        let ui = UIColor(color).resolvedColor(
            with: UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
        return (Double(r), Double(g), Double(b))
    }

    private var contrastRows: [(String, Double?)] {
        let pairs: [(String, Color, Color)] = [
            ("正文墨色 / 纸面", Ky.ink, Ky.bg),
            ("次要文字 / 纸面", Ky.sub, Ky.bg),
            ("青黛 / 纸面", Ky.qingdai, Ky.bg),
            ("朱砂 / 纸面", Ky.cinnabar, Ky.bg),
            ("正文墨色 / 卡面", Ky.ink, Ky.card),
            ("次要文字 / 卡面", Ky.sub, Ky.card),
        ]
        return pairs.map { name, fg, bg in
            guard let f = rgb(fg), let b = rgb(bg) else { return (name, nil) }
            return (name, Self.contrastRatio(fg: f, bg: b))
        }
    }

    private var summary: [(KyPerf.Point, KyPerf.Record, Int)] {
        KyPerf.Point.allCases.compactMap { point in
            let rows = records.filter { $0.point == point }
            guard let latest = rows.first else { return nil }
            return (point, latest, rows.count)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("性能记录").font(KanyuV6.Typography.pageTitle)
                    .accessibilityAddTraits(.isHeader)
                Text("本机最近耗时（内存记录，退出 App 清除；不含姓名、生辰、检索词）。耗时只说明这台手机这次跑了多久，不作优化结论。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if records.isEmpty {
                    Text("暂无记录。排一次盘、搜一次古籍或生成一次长图后回来查看。")
                        .foregroundStyle(Ky.sub).kyCard()
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("各打点最近一次").font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(Array(summary.enumerated()), id: \.offset) { _, row in
                            let (point, latest, count) = row
                            LabeledContent(point.displayName,
                                           value: String(format: "%.1f ms · 共 %d 次",
                                                         latest.milliseconds, count))
                                .font(.callout)
                                .accessibilityLabel("\(point.displayName)，最近 \(String(format: "%.1f", latest.milliseconds)) 毫秒，共 \(count) 次")
                        }
                    }.kyCard()
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最近记录（新到旧）").font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(records.prefix(20)) { record in
                            HStack {
                                Text(record.point.displayName).font(.callout)
                                Spacer()
                                Text(String(format: "%.1f ms", record.milliseconds)
                                     + (KyPerf.isSlow(record) ? " · 偏慢" : ""))
                                    .font(.callout)
                                    .foregroundStyle(KyPerf.isSlow(record)
                                                     ? Ky.cinnabar : Ky.sub)
                                Text(record.date.formatted(date: .omitted, time: .standard))
                                    .font(.caption).foregroundStyle(Ky.sub)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        HStack(spacing: 12) {
                            ShareLink(item: KyPerf.exportText(records: records)) {
                                Label("导出性能记录文本", systemImage: "square.and.arrow.up")
                            }.buttonStyle(.bordered)
                                .accessibilityIdentifier("perf.exportText")
                            Button("清除性能记录", role: .destructive) {
                                KyPerf.clearRecords(); records = []
                            }.buttonStyle(.bordered)
                        }
                    }.kyCard()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("对比度审计（当前外观）").font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text("WCAG 对比度：正文建议 ≥ 4.5，大字/图标 ≥ 3。只标注实测值，不自动改色。")
                        .font(.caption).foregroundStyle(Ky.sub)
                    ForEach(Array(contrastRows.enumerated()), id: \.offset) { _, row in
                        let (name, ratio) = row
                        LabeledContent(name, value: ratio.map {
                            String(format: "%.2f : 1%@", $0, $0 >= 4.5 ? " ✓" : $0 >= 3 ? "（仅大字）" : "（偏低）")
                        } ?? "无法解析")
                        .font(.callout)
                    }
                }.kyCard()
            }.padding(16).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("性能记录").navigationBarTitleDisplayMode(.inline)
        .onAppear { records = KyPerf.recentRecords() }
        .refreshable { records = KyPerf.recentRecords() }
    }
}
