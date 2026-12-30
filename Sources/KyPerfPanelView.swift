import SwiftUI
import UIKit

/// 658 性能证据呈现 + 对比度审计（只读）。
/// 数据来自 KyPerf 内存环形缓冲：只含打点名、耗时、计数、时刻，
/// 无姓名/生辰/检索词/标题，不落盘、不上传，退出 App 即清。
@MainActor
struct KyPerfPanelView: View {
    @State private var records: [KyPerf.Record] = []
    @State private var showClearConfirm = false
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

    /// 660 对比度判定（纯函数）：正文 ≥4.5 通过，≥3 仅大字，其余偏低。
    nonisolated static func contrastVerdict(_ ratio: Double) -> String {
        ratio >= 4.5 ? "✓" : ratio >= 3 ? "（仅大字）" : "（偏低）"
    }

    /// 661 对比度审计导出文本（纯函数）：只含配对名与比值判定。
    nonisolated static func contrastExportText(
        sections: [(String, [(String, Double?)])]) -> String {
        var lines = ["三术合参对比度审计（WCAG）",
                     "正文建议 ≥ 4.5，大字/图标 ≥ 3。只标注，不自动改色。"]
        for (title, rows) in sections {
            lines.append("")
            lines.append(title)
            for (name, ratio) in rows {
                lines.append(name + "：" + (ratio.map {
                    String(format: "%.2f : 1%@", $0, contrastVerdict($0))
                } ?? "无法解析"))
            }
        }
        return lines.joined(separator: "\n")
    }

    /// 662 对比度汇总（纯函数）：通过/仅大字/偏低/无法解析计数；
    /// 只数既有判定，不改阈值、不改色。
    nonisolated static func contrastSummaryText(
        rows: [(String, Double?)]) -> String {
        var pass = 0, largeOnly = 0, low = 0, unresolved = 0
        for (_, ratio) in rows {
            guard let ratio else { unresolved += 1; continue }
            if ratio >= 4.5 { pass += 1 }
            else if ratio >= 3 { largeOnly += 1 }
            else { low += 1 }
        }
        var parts = ["通过 \(pass) 组"]
        if largeOnly > 0 { parts.append("仅大字 \(largeOnly) 组") }
        if low > 0 { parts.append("偏低 \(low) 组") }
        if unresolved > 0 { parts.append("无法解析 \(unresolved) 组") }
        return "汇总：" + parts.joined(separator: " · ")
    }

    private func rgb(_ color: Color,
                     scheme: ColorScheme) -> (Double, Double, Double)? {
        let ui = UIColor(color).resolvedColor(
            with: UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
        return (Double(r), Double(g), Double(b))
    }

    private func contrastRows(scheme: ColorScheme) -> [(String, Double?)] {
        let pairs: [(String, Color, Color)] = [
            ("正文墨色 / 纸面", Ky.ink, Ky.bg),
            ("次要文字 / 纸面", Ky.sub, Ky.bg),
            ("青黛 / 纸面", Ky.qingdai, Ky.bg),
            ("朱砂 / 纸面", Ky.cinnabar, Ky.bg),
            ("正文墨色 / 卡面", Ky.ink, Ky.card),
            ("次要文字 / 卡面", Ky.sub, Ky.card),
        ]
        return pairs.map { name, fg, bg in
            guard let f = rgb(fg, scheme: scheme),
                  let b = rgb(bg, scheme: scheme) else { return (name, nil) }
            return (name, Self.contrastRatio(fg: f, bg: b))
        }
    }

    /// 660 趋势小图：最近 12 次耗时柱，朱砂为超过慢阈值的单次。
    @ViewBuilder
    private func trendBars(point: KyPerf.Point) -> some View {
        let values = KyPerf.trendValues(records: records, point: point)
        if values.count > 1 {
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(KyPerf.normalizedTrend(values).enumerated()),
                        id: \.offset) { index, height in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(values[index]
                              > KyPerf.slowThresholdMs(for: point)
                              ? Ky.cinnabar : Ky.qingdai)
                        .frame(width: 6, height: 4 + 20 * height)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(("\(point.displayName)最近 \(values.count) 次耗时趋势，"
                + "最慢 \(String(format: "%.1f", values.max() ?? 0)) 毫秒，"
                + "最近 \(String(format: "%.1f", values.last ?? 0)) 毫秒").scriptConverted)
            .accessibilityIdentifier("perf.trend")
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
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("性能记录".scriptConverted).font(KanyuV6.Typography.pageTitle)
                    .accessibilityAddTraits(.isHeader)
                Text("本机最近耗时（内存记录，退出 App 清除；不含姓名、生辰、检索词）。耗时只说明这台手机这次跑了多久，不作优化结论。".scriptConverted)
                    .font(.footnote).foregroundStyle(Ky.sub)
                if records.isEmpty {
                    KanyuV6EmptyState(
                        symbol: "gauge.with.dots.needle.33percent",
                        title: "暂无性能记录",
                        message: "排一次盘、搜一次古籍或生成一次长图后回来查看。记录只在本机内存，退出 App 清除。")
                        .kyCard()
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("各打点最近一次".scriptConverted).font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        if let overall = KyPerf.overallStats(records: records) {
                            Text((String(format: "全部打点共 %d 次 · 平均 %.1f ms · 中位 %.1f ms · 最慢 %.1f ms",
                                        overall.count, overall.averageMs,
                                        overall.medianMs, overall.slowestMs)
                                 + (overall.slowCount > 0
                                    ? " · 偏慢 \(overall.slowCount) 次" : "")).scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                                .accessibilityIdentifier("perf.overallStats")
                        }
                        ForEach(Array(summary.enumerated()), id: \.offset) { _, row in
                            let (point, latest, count) = row
                            LabeledContent(point.displayName.scriptConverted,
                                           value: String(format: "%.1f ms · 共 %d 次".scriptConverted,
                                                         latest.milliseconds, count))
                                .font(.callout)
                                .accessibilityLabel("\(point.displayName.scriptConverted)，最近 \(String(format: "%.1f", latest.milliseconds)) 毫秒，共 \(count) 次")
                            if let stats = KyPerf.stats(records: records, point: point) {
                                Text((String(format: "平均 %.1f ms · 中位 %.1f ms · 最慢 %.1f ms",
                                            stats.averageMs, stats.medianMs, stats.slowestMs)
                                     + (stats.slowCount > 0
                                        ? " · 偏慢 \(stats.slowCount) 次" : "")).scriptConverted)
                                    .font(.caption).foregroundStyle(Ky.sub)
                                    .accessibilityIdentifier("perf.stats")
                            }
                            trendBars(point: point)
                        }
                    }.kyCard()
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最近记录（新到旧）".scriptConverted).font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(records.prefix(20)) { record in
                            HStack {
                                Text(record.point.displayName.scriptConverted).font(.callout)
                                Spacer()
                                Text(String(format: "%.1f ms", record.milliseconds)
                                     + (KyPerf.isSlow(record) ? " · 偏慢".scriptConverted : ""))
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
                                Label("导出性能记录文本".scriptConverted, systemImage: "square.and.arrow.up").frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            }.buttonStyle(.bordered)
                                .accessibilityIdentifier("perf.exportText")
                            Button("清除性能记录".scriptConverted, role: .destructive) {
                                showClearConfirm = true
                            }.buttonStyle(.bordered).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                        }
                    }.kyCard()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("对比度审计（明暗双外观）".scriptConverted).font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text("WCAG 对比度：正文建议 ≥ 4.5，大字/图标 ≥ 3。当前外观与另一外观都实测标注，不自动改色。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    ForEach([scheme, scheme == .dark ? .light : .dark],
                            id: \.self) { appearance in
                        Text((appearance == scheme
                             ? (appearance == .dark ? "深色（当前）" : "浅色（当前）")
                             : (appearance == .dark ? "深色（复核）" : "浅色（复核）")).scriptConverted)
                            .font(.subheadline.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        ForEach(Array(contrastRows(scheme: appearance)
                            .enumerated()), id: \.offset) { _, row in
                            let (name, ratio) = row
                            LabeledContent(name.scriptConverted, value: ratio.map {
                                String(format: "%.2f : 1%@",
                                       $0, Self.contrastVerdict($0))
                            } ?? "无法解析".scriptConverted)
                            .font(.callout)
                        }
                        Text(Self.contrastSummaryText(
                            rows: contrastRows(scheme: appearance)).scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                            .accessibilityIdentifier("perf.contrastSummary")
                    }
                    ShareLink(item: Self.contrastExportText(sections: [
                        (scheme == .dark ? "深色（当前）" : "浅色（当前）",
                         contrastRows(scheme: scheme)),
                        (scheme == .dark ? "浅色（复核）" : "深色（复核）",
                         contrastRows(scheme: scheme == .dark ? .light : .dark)),
                    ])) {
                        Label("导出对比度审计文本".scriptConverted, systemImage: "square.and.arrow.up").frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                    }.buttonStyle(.bordered)
                        .accessibilityIdentifier("perf.contrastExport")
                }.kyCard()
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("性能记录".scriptConverted).navigationBarTitleDisplayMode(.inline)
        .onAppear { records = KyPerf.recentRecords() }
        .refreshable { records = KyPerf.recentRecords() }
        .confirmationDialog("清除性能记录？".scriptConverted, isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清除".scriptConverted, role: .destructive) {
                KyPerf.clearRecords(); records = []
            }
            Button("取消".scriptConverted, role: .cancel) {}
        } message: {
            Text("只清内存里的性能打点记录（退出 App 本来也会清），不影响人物档案与报告；清后本页列表为空。".scriptConverted)
        }
    }
}
