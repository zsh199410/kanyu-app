// 报告中心（UI 2.0 P3 新建，2026-11-08）：已生成命书与海报的历史列表，按人物归档。
// 只读已生成文件：扫描临时目录与 Documents 下「命书-*.pdf」「poster-*.png」「ziwei-poster-*.png」
// 「hecan-poster-*.png」，按修改时间（即生成时间）倒序；不改 people.json／forecasts.json 等存储结构，
// 不新增存储键——命书或海报一经生成即落盘，中心自动出现，无需另记。
// 生成时间取文件修改时间；同名人物合并为一组（文件名只带姓名，不带 id）。
import SwiftUI

/// 报告中心一条历史记录（只读文件派生，不落库）
/// G1：命书条目另带档位（tierName：简洁／专业／完整；旧文件无档位后缀时按专业计，
/// 因旧版单格式输出即等同专业档）与版本哈希短码（hashShort：PDF 元数据 Keywords 内
/// contentHash 前 12 位，读不到时用文件名短码兜底，旧文件为 nil）。
struct ReportHistoryEntry: Identifiable {
    let id: URL
    let url: URL
    let personName: String
    let kind: String
    let icon: String
    let generatedAt: Date
    let sizeKB: Int
    let tierName: String?
    let hashShort: String?
}

enum ReportHistory {
    /// 扫描已生成文件并按生成时间倒序返回
    static func scan() -> [ReportHistoryEntry] {
        var urls: [URL] = []
        let fm = FileManager.default
        let dirs = [fm.temporaryDirectory, fm.urls(for: .documentDirectory, in: .userDomainMask)[0]]
        for dir in dirs {
            guard let list = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: [.skipsHiddenFiles]) else { continue }
            for u in list {
                let name = u.lastPathComponent
                if name.hasPrefix("命书-") && u.pathExtension == "pdf" { urls.append(u) }
                if name.hasPrefix("poster-") && u.pathExtension == "png" { urls.append(u) }
                if name.hasPrefix("ziwei-poster-") && u.pathExtension == "png" { urls.append(u) }
                if name.hasPrefix("hecan-poster-") && u.pathExtension == "png" { urls.append(u) }
            }
        }
        var archived: [URL] = []
        if let directory = try? ReportExportArchive.rootDirectory(),
           let walker = fm.enumerator(at: directory, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: [.skipsHiddenFiles]) {
            for case let url as URL in walker {
                let kind = ExportManager.kind(of: url.lastPathComponent)
                if (kind == .report && url.pathExtension == "pdf") ||
                    ([.poster, .ziweiPoster, .hecanPoster, .palmPoster].contains(kind) && url.pathExtension == "png") {
                    archived.append(url)
                }
            }
        }
        // makePDF keeps its tested temporary URL; hide that duplicate when its durable copy exists.
        let archivedPDFNames = Set(archived.filter { $0.pathExtension == "pdf" }.map { $0.lastPathComponent })
        urls.removeAll { url in
            url.pathExtension == "pdf" && archivedPDFNames.contains(url.lastPathComponent) &&
                url.deletingLastPathComponent().standardizedFileURL == fm.temporaryDirectory.standardizedFileURL
        }
        urls.append(contentsOf: archived)
        var seen: Set<URL> = []
        var out: [ReportHistoryEntry] = []
        for u in urls {
            if seen.contains(u) { continue }
            seen.insert(u)
            if let e = entry(for: u) { out.append(e) }
        }
        return out.sorted { $0.generatedAt > $1.generatedAt }
    }

    private static func entry(for url: URL) -> ReportHistoryEntry? {
        // 复用目录枚举已预取的修改时间/大小，不再逐文件查属性
        guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]) else { return nil }
        let date = values.contentModificationDate ?? Date()
        let size = values.fileSize ?? 0
        let raw = url.deletingPathExtension().lastPathComponent
        let kind: String
        let icon: String
        let personName: String
        var tierName: String? = nil
        var hashShort: String? = nil
        if raw.hasPrefix("命书-") {
            kind = "命书 PDF"
            icon = "doc.text.fill"
            let rest = String(raw.dropFirst("命书-".count))
            let parsed = parseReportFileName(rest)
            personName = parsed.name
            tierName = parsed.tier
            // 哈希优先读 PDF 元数据（权威来源），读不到时用文件名短码兜底
            hashShort = pdfHashShort(for: url) ?? parsed.hash
        } else if raw.hasPrefix("ziwei-poster-") {
            kind = "紫微命盘海报"
            icon = "moon.stars.fill"
            personName = stripStyleSuffix(String(raw.dropFirst("ziwei-poster-".count)))
        } else if raw.hasPrefix("hecan-poster-") {
            kind = "合参海报"
            icon = "sparkles"
            personName = stripStyleSuffix(String(raw.dropFirst("hecan-poster-".count)))
        } else if raw.hasPrefix("palm-poster-") {
            kind = "手相面相鉴定海报"
            icon = "hand.raised.fill"
            personName = String(raw.dropFirst("palm-poster-".count))
        } else {
            if raw.contains("-yucedan") {
                kind = "尊享预测单长图"
                icon = "doc.richtext.fill"
            } else {
                kind = "八字命盘海报"
                icon = "photo.fill"
            }
            personName = stripStyleSuffix(String(raw.dropFirst("poster-".count)))
        }
        return ReportHistoryEntry(id: url, url: url, personName: personName, kind: kind, icon: icon, generatedAt: date, sizeKB: max(1, size / 1024), tierName: tierName, hashShort: hashShort)
    }

    /// 解析 G1 命书文件名（不含扩展名、不含「命书-」前缀）：
    /// 新格式「姓名-档位-yyyyMMdd-HHmmss-哈希12位」，旧格式只有姓名。
    /// 姓名本身可含「-」，故从末尾倒推校验四段（档位／8 位日期／6 位时间／12 位 hex），
    /// 校验失败即按旧文件处理：姓名为整段、档位按专业计、哈希为空。
    private static func parseReportFileName(_ rest: String) -> (name: String, tier: String, hash: String?) {
        let parts = rest.split(separator: "-", omittingEmptySubsequences: false).map { String($0) }
        let tiers = ["简洁", "专业", "完整"]
        if parts.count >= 5 {
            let hash = parts[parts.count - 1]
            let time = parts[parts.count - 2]
            let day = parts[parts.count - 3]
            let tier = parts[parts.count - 4]
            let hashOK = hash.count == 12 && hash.allSatisfy { $0.isHexDigit }
            let timeOK = time.count == 6 && time.allSatisfy { $0.isNumber }
            let dayOK = day.count == 8 && day.allSatisfy { $0.isNumber }
            if hashOK && timeOK && dayOK && tiers.contains(tier) {
                let name = parts[0..<(parts.count - 4)].joined(separator: "-")
                return (name: name, tier: tier, hash: hash)
            }
        }
        return (name: rest, tier: "专业", hash: nil)
    }

    /// 读 PDF 元数据 Keywords 中的 contentHash（G1 版本锁定的权威来源），返回前 12 位短码；
    /// 元数据缺失或无 contentHash 时返回 nil（调用方用文件名短码兜底）。
    private static func pdfHashShort(for url: URL) -> String? {
        guard let doc = CGPDFDocument(url as CFURL) else { return nil }
        guard let info = doc.info else { return nil }
        var value: CGPDFStringRef?
        guard CGPDFDictionaryGetString(info, "Keywords", &value) else { return nil }
        guard let value = value else { return nil }
        guard let text = CGPDFStringCopyTextString(value) as String? else { return nil }
        for part in text.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1).map { String($0) }
            if kv.count == 2 && kv[0] == "contentHash" {
                return String(kv[1].prefix(12))
            }
        }
        return nil
    }

    /// 去掉文件名末尾的款式后缀（-song／-yucedan 为现行款；-xuan／-ink 为已砍款式旧文件兼容），余下即命主姓名
    private static func stripStyleSuffix(_ s: String) -> String {
        for suffix in ["-yucedan", "-zhusha", "-xuanye", "-song", "-xuan", "-ink"] {
            if s.hasSuffix(suffix) { return String(s.dropLast(suffix.count)) }
        }
        return s
    }
}

struct ReportCenterView: View {
    var person: Person? = nil
    @State private var entries: [ReportHistoryEntry] = []
    // UI 2.1 第6批：筛选范围跨启动保留（SceneStorage）
    @SceneStorage("reportCenter.scope") private var scope = 0   // 0：仅看此人（有指定人物时默认） 1：全部

    private var shown: [ReportHistoryEntry] {
        if person == nil || scope == 1 { return entries }
        guard let name = person?.name else { return entries }
        return entries.filter { $0.personName == name }
    }

    private var grouped: [(String, [ReportHistoryEntry])] {
        var order: [String] = []
        var map: [String: [ReportHistoryEntry]] = [:]
        for e in shown {
            let key = e.personName.isEmpty ? "未命名" : e.personName
            if map[key] == nil { order.append(key) }
            map[key, default: []].append(e)
        }
        // G1：组内按档位分组（简洁 → 专业 → 完整 → 无档位），同档内按生成时间倒序
        return order.map { key in
            let sorted = (map[key] ?? []).sorted { a, b in
                let oa = a.tierName.flatMap { ReportTier(rawValue: $0)?.sortOrder } ?? 99
                let ob = b.tierName.flatMap { ReportTier(rawValue: $0)?.sortOrder } ?? 99
                if oa != ob { return oa < ob }
                return a.generatedAt > b.generatedAt
            }
            return (key, sorted)
        }
    }

    /// G1：命书档位计数行（只读扫描派生，不落库）
    private var tierSummary: String? {
        let books = entries.filter { $0.kind == "命书 PDF" }
        if books.isEmpty { return nil }
        var counts: [String: Int] = [:]
        for e in books {
            let t = e.tierName ?? "专业"
            counts[t, default: 0] += 1
        }
        let parts = ["简洁", "专业", "完整"].map { t in "\(t) \(counts[t] ?? 0)" }
        return "命书档位：" + parts.joined(separator: " · ") + " 份"
    }

    // 静态单例：逐行渲染不再每行新建 DateFormatter
    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.timeZone = TimeZone(secondsFromGMT: 8 * 3600)
        return f
    }()

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                if let p = person {
                    Picker("范围".scriptConverted, selection: $scope) {
                        Text("仅看 ".scriptConverted + (p.name.isEmpty ? "此人" : p.name)).tag(0)
                        Text("全部".scriptConverted).tag(1)
                    }
                    .pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: scope)
                }
                // G8：年度报告区段——有指定人物时链到该人当年年度报告页；无指定人物时只链档案。
                if !shown.isEmpty {
                    AutoModuleAIPanel(title: "报告中心", facts: Dictionary(grouping: shown, by: { $0.kind }).keys.sorted().map { kind in LocalAIFact(id: kind, title: kind, value: "\(shown.filter { $0.kind == kind }.count) 份") }, rule: "当前可见档案的类型计数 · 不读取文件内容或姓名")
                }
                KyHomeSection(title: "AI 辅助资料报告", trailing: "") {
                    NavigationLink {
                        EvidenceReportArchiveView(ownerID: scope == 1 ? nil : person?.id)
                    } label: {
                        annualEntryRow(icon: "doc.text.fill", title: "资料报告归档",
                                       subtitle: "三术原生与 AI 辅助报告 · UUID 隔离 · 主动保存")
                    }.buttonStyle(KyPressButtonStyle())
                }
                KyHomeSection(title: "年度报告", trailing: "") {
                    VStack(spacing: KanyuV6.Metric.spaceS) {
                        if let p = person {
                            NavigationLink {
                                AnnualReportView(
                                    chart: BaziEngine.cachedPaipan(clock: p.birthDate, gender: p.gender, longitude: p.useLongitude ? p.longitude : nil),
                                    name: p.name,
                                    initialYear: Calendar.current.component(.year, from: Date())
                                )
                            } label: {
                                annualEntryRow(icon: "calendar.badge.clock", title: "年度报告 · ".scriptConverted + (p.name.isEmpty ? "此人" : p.name), subtitle: "连续 12 个流年聚合＋年度 verdict".scriptConverted)
                            }.buttonStyle(KyPressButtonStyle())
                        }
                        NavigationLink {
                            AnnualArchiveView(person: person)
                        } label: {
                            annualEntryRow(icon: "archivebox", title: "年度档案".scriptConverted, subtitle: "按人物＋年份列出已生成的年度报告".scriptConverted)
                        }.buttonStyle(KyPressButtonStyle())
                    }
                }
                if entries.isEmpty {
                    KyEmptyState(icon: "tray", title: "还没有已生成的报告", message: "在命主详情页点「生成命书文件」，或在各结果页导出海报，生成后会自动出现在这里。")
                } else {
                    HStack(spacing: KanyuV6.Metric.rowGap) {
                        KyMetricCard(label: "命书 PDF", value: "\(entries.filter { $0.kind == "命书 PDF" }.count) 份")
                        KyMetricCard(label: "海报", value: "\(entries.filter { $0.kind != "命书 PDF" }.count) 张")
                    }
                    if let summary = tierSummary {
                        Text(summary.scriptConverted)
                            .font(.caption2).foregroundStyle(Ky.sub).lineSpacing(KanyuV6.Typography.noteLineSpacing)
                            .padding(.horizontal, 2)
                    }
                    if shown.isEmpty {
                        KyEmptyState(icon: "person.crop.circle.badge.questionmark", title: "此人还没有报告", message: "切换到「全部」可看其他人的已生成报告。")
                    } else {
                        ForEach(grouped, id: \.0) { g in
                            KyHomeSection(title: g.0, trailing: "共 \(g.1.count) 份") {
                                VStack(spacing: KanyuV6.Metric.spaceS) {
                                    ForEach(g.1) { e in historyRow(e) }
                                }
                            }
                        }
                    }
                }
                Text("只读历史：中心不存报告本身，只列出本机已生成的文件；删除文件后对应条目自动消失。".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub).lineSpacing(KanyuV6.Typography.noteLineSpacing)
                    .padding(.horizontal, 2)
            }
            .padding(.horizontal, KanyuV6.Metric.pageInset)
            .padding(.top, KanyuV6.Metric.spaceS)
            .padding(.bottom, 100)
        }
        .background(Ky.bg)
        .navigationTitle("报告中心".scriptConverted)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        // 扫描含递归枚举与逐份 PDF 元数据读取，放后台不卡首帧
        .task { entries = await Task.detached(priority: .userInitiated) { ReportHistory.scan() }.value }
        .refreshable { entries = await Task.detached(priority: .userInitiated) { ReportHistory.scan() }.value }
    }

    /// G8：年度报告区段入口行（与 historyRow 同款式，无分享按钮；标题与副标题由调用方一次转换）
    private func annualEntryRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: icon)
                .font(.system(size: KanyuV6.Metric.iconGlyphSize, weight: .semibold))
                .foregroundStyle(Ky.qingdai)
                .accessibilityHidden(true)
                .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                .background(Ky.qingdai.opacity(KanyuV6.Metric.tintFillOpacity))
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                    .strokeBorder(Ky.qingdai.opacity(KanyuV6.Metric.cardStrokeOpacity), lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                Text(title)
                    .font(.subheadline).fontWeight(.bold).foregroundStyle(Ky.ink)
                Text(subtitle)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }
            Spacer()
            Image(systemName: "chevron.right").font(KanyuV6.Typography.rowChevron).foregroundStyle(Ky.sub).accessibilityHidden(true)
        }
        .padding(.horizontal, KanyuV6.Metric.rowGap)
        .padding(.vertical, KanyuV6.Metric.rowGap)
        .background(Ky.elevated)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
    }

    private func historyRow(_ e: ReportHistoryEntry) -> some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: e.icon)
                .font(.system(size: KanyuV6.Metric.iconGlyphSize, weight: .semibold))
                .foregroundStyle(Ky.qingdai)
                .accessibilityHidden(true)
                .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                .background(Ky.qingdai.opacity(KanyuV6.Metric.tintFillOpacity))
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                    .strokeBorder(Ky.qingdai.opacity(KanyuV6.Metric.cardStrokeOpacity), lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                HStack(spacing: KanyuV6.Metric.spaceS) {
                    Text(e.kind.scriptConverted)
                        .font(.subheadline).fontWeight(.bold).foregroundStyle(Ky.ink)
                    if let tier = e.tierName {
                        Text(tier.scriptConverted)
                            .font(.caption2).fontWeight(.semibold).foregroundStyle(Ky.qingdai)
                            .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                            .background(Ky.qingdai.opacity(KanyuV6.Metric.tintFillOpacity))
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(Ky.qingdai.opacity(KanyuV6.Metric.cardStrokeOpacity), lineWidth: KanyuV6.Metric.hairline))
                    }
                }
                if let hash = e.hashShort {
                    Text("\(Self.dateFmt.string(from: e.generatedAt)) · \(e.sizeKB) KB · 哈希 \(hash)")
                        .font(.caption2).foregroundStyle(Ky.sub).monospacedDigit().lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                } else {
                    Text("\(Self.dateFmt.string(from: e.generatedAt)) · \(e.sizeKB) KB")
                        .font(.caption2).foregroundStyle(Ky.sub).monospacedDigit().lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                }
            }
            Spacer()
            ShareLink(item: e.url) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold))
                    .foregroundStyle(Ky.qingdai)
                    .frame(width: KanyuV6.Metric.minimumHitTarget, height: KanyuV6.Metric.minimumHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("分享".scriptConverted)
        }
        .padding(.horizontal, KanyuV6.Metric.rowGap)
        .padding(.vertical, KanyuV6.Metric.rowGap)
        .background(Ky.elevated)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
    }
}
