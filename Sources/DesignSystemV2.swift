// 设计系统 v5（2026-11-05 UI/UX 全面升级版：对齐《模板规范-2026-10-29.md》「宋纸·青黛」与夜间「暗夜玄金」）
// 铁律：盘面永远是不透明的宋纸；玻璃只许出现在浮动控制层（导航/时间胶囊），且只用 regular；
// 颜色永不单独编码（干支五行色必配文字或属性小标）；数字一律等宽对齐；朱砂点缀全屏克制使用。
import SwiftUI
import LunarSwift

enum KyV2 {
    // 五行色（双编码：降饱和宋韵五色＋文字标签并行，正文对比 ≥4.5:1）
    static let wuxingNames = ["木", "火", "土", "金", "水"]
    static var wuxingColors: [Color] { KanyuV6.elementColors }

    static func tabular(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }

    /// 干支单字对应的五行名称（木/火/土/金/水）
    static func element(ofChar ch: Character) -> String {
        switch ch {
        case "甲", "乙", "寅", "卯": return "木"
        case "丙", "丁", "巳", "午": return "火"
        case "戊", "己", "辰", "戌", "丑", "未": return "土"
        case "庚", "辛", "申", "酉": return "金"
        case "壬", "癸", "亥", "子": return "水"
        default: return ""
        }
    }

    /// 五行名称对应的索引
    static func elementIndex(_ el: String) -> Int? {
        wuxingNames.firstIndex(of: el)
    }

    /// 五行名称对应的主题色
    static func color(forElement el: String) -> Color {
        if let idx = elementIndex(el) { return wuxingColors[idx] }
        return Ky.ink
    }

    /// 干支单字对应的五行语义色
    static func color(forChar ch: Character) -> Color {
        color(forElement: element(ofChar: ch))
    }

    /// 干支单字对应的浅底色（用于柱卡或标签底纹）
    static func bgTint(forChar ch: Character) -> Color {
        color(forChar: ch).opacity(0.11)
    }

    /// 663 UI: press feedback scale (pure). Reduce Motion = no shrink.
    static func pressScale(reduceMotion: Bool) -> CGFloat {
        reduceMotion ? 1 : KanyuV6.Metric.pressScale
    }
    /// 663 UI: badge horizontal padding, shared with KanyuV6Badge.
    static let badgeHorizontalPadding: CGFloat = 10

    /// 十神简称（用于紧凑盘面标签）
    static func shiShenShort(_ ss: String) -> String {
        switch ss {
        case "比肩": return "比"
        case "劫财": return "劫"
        case "食神": return "食"
        case "伤官": return "伤"
        case "偏财": return "才"
        case "正财": return "财"
        case "七杀": return "杀"
        case "正官": return "官"
        case "偏印": return "枭"
        case "正印": return "印"
        case "日主": return "日主"
        default: return ss
        }
    }
}

// 通用语义胶囊标签
struct KyBadge: View {
    @Environment(\.colorScheme) private var badgeScheme
    let text: String
    var color: Color = Ky.qingdai
    var filled: Bool = false
    var body: some View {
        Text(text.scriptConverted)
            .font(KanyuV6.Typography.badge)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, KyV2.badgeHorizontalPadding).padding(.vertical, KanyuV6.Metric.badgePaddingV)
            .background(filled ? color : color.opacity(KanyuV6.Metric.badgeFillOpacity))
            .foregroundStyle(filled ? KanyuV6.readableForeground(on: color, scheme: badgeScheme) : color)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(filled ? 0 : KanyuV6.Metric.badgeStrokeOpacity),
                                            lineWidth: KanyuV6.Metric.hairline)
                        .allowsHitTesting(false))
    }
}

// 五行横条（禁饼图：横条＋等宽数字＋气势强弱定性标签＋来源计法注脚）
struct WuxingBarsView: View {
    let percents: [Double]  // 木火土金水，合计 100
    private func stateLabel(_ p: Double) -> (String, Color) {
        if p >= 32 { return ("偏旺", Ky.cinnabar) }
        if p >= 22 { return ("得势", Ky.qingdai) }
        if p >= 12 { return ("中和", Ky.jade) }
        if p >= 3  { return ("偏弱", Ky.gold) }
        return ("缺显", Ky.sub)
    }
    var body: some View {
        // 一个 GeometryReader 量整组宽度（原先每行一个，共 5 次布局）；行高定死 24，容器高由行数算出；
        // 整组光栅化一次（.drawingGroup）：滑动只是位移，不触发重绘
        let rows = min(KyV2.wuxingNames.count, percents.count)
        if rows == 0 {
            return AnyView(Text("暂无五行占比。".scriptConverted)
                .font(KanyuV6.Typography.rowDetail).foregroundStyle(Ky.sub)
                .lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                .fixedSize(horizontal: false, vertical: true))
        }
        return AnyView(GeometryReader { geo in
            let trackW = max(40, geo.size.width - 128)  // 24 名称＋38 百分比＋36 标签＋3×10 间距
            VStack(spacing: KanyuV6.Metric.chartRowGap) {
                ForEach(0..<rows, id: \.self) { i in
                    let p = percents[i]
                    let st = stateLabel(p)
                    HStack(spacing: KanyuV6.Metric.chartColumnGap) {
                        Text(KyV2.wuxingNames[i])
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(KyV2.wuxingColors[i])
                            .frame(width: KanyuV6.Metric.chartNameTile, height: KanyuV6.Metric.chartNameTile)
                            .background(KyV2.wuxingColors[i].opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.chartNameRadius))
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: KanyuV6.Metric.chartBarRadius).fill(Ky.line.opacity(KanyuV6.Metric.chartTrackOpacity))
                            RoundedRectangle(cornerRadius: KanyuV6.Metric.chartBarRadius)
                                .fill(
                                    LinearGradient(
                                        colors: [KyV2.wuxingColors[i].opacity(0.85), KyV2.wuxingColors[i]],
                                        startPoint: .leading, endPoint: .trailing
                                    )
                                )
                                .frame(width: max(KanyuV6.Metric.chartBarMinFill, trackW * CGFloat(min(max(p, 0), 100)) / 100))
                        }
                        .frame(width: trackW, height: KanyuV6.Metric.chartBarHeight)
                        Text(String(format: "%.0f%%", p))
                            .font(KyV2.tabular(13, weight: .semibold)).foregroundStyle(Ky.ink)
                            .frame(width: KanyuV6.Metric.chartValueWidth, alignment: .trailing)
                        Text(st.0.scriptConverted)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(st.1)
                            .padding(.horizontal, KanyuV6.Metric.chartStatePaddingH).padding(.vertical, KanyuV6.Metric.chartStatePaddingV)
                            .background(st.1.opacity(0.12))
                            .clipShape(Capsule())
                            .frame(width: KanyuV6.Metric.chartStateWidth, alignment: .leading)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(height: CGFloat(rows) * KanyuV6.Metric.chartNameTile + CGFloat(max(0, rows - 1)) * KanyuV6.Metric.chartRowGap)
        .drawingGroup())
    }
}

// 五级时间胶囊（学文墨天机底部时间转盘的单手逻辑，形态按 v5：青黛主色高对比切换）
struct TimeCapsuleBar: View {
    let levels: [String]
    let enabled: [Bool]
    @Binding var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        HStack(spacing: KanyuV6.Metric.spaceXS) {
            ForEach(levels.indices, id: \.self) { i in
                let isEnabled = enabled.indices.contains(i) && enabled[i]
                let isSelected = selection == i
                Button {
                    if isEnabled {
                        withAnimation(reduceMotion ? nil : KyMotion.toggle) { selection = i }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(levels[i].scriptConverted)
                            .font(.caption)
                            .fontWeight(isSelected ? .bold : .medium)
                        if !isEnabled {
                            Text("待开".scriptConverted).font(.system(size: 8)).foregroundStyle(Ky.sub)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, KanyuV6.Metric.spaceS)
                    .background(isSelected ? Ky.qingdai : Color.clear)
                    .foregroundStyle(isSelected ? Color.white : (isEnabled ? Ky.ink : Ky.sub.opacity(0.6)))
                    .clipShape(Capsule())
                    .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!isEnabled)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(KanyuV6.Metric.spaceXS)
        .background(Ky.elevated)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Ky.line.opacity(0.8), lineWidth: KanyuV6.Metric.hairline))
    }
}

// 依据链组件 v5（白话结论高可读行距 ＋ 浅染底色盒装「盘面事实 / 典籍根据」三段式）
/// 依据链文本繁体转换：典籍原文照录句不转（P5 口径），其余走 .scriptConverted。
/// 黑名单只收已逐条核实的原文照录句——InterpretModule dimensions() 内两处
/// （《滴天髓》何知章「何知其人贵，官星有理会」、《素问》「肝开窍于目」）
/// ＋一处存疑按保守口径不接（财富量级蓄水池「财有库，发则能存」未在《三命通会》查到原文照录）。
/// 其余 86 条 links 均为生成式盘面事实／现代规则转述／通说，全可接。
private func evidenceLinkText(_ text: String) -> String {
    let verbatim = ["何知其人贵，官星有理会", "肝开窍于目", "财有库，发则能存"]
    if verbatim.contains(where: { text.contains($0) }) { return text }
    return text.scriptConverted
}

struct EvidenceChainView: View {
    let conclusion: String
    let links: [(label: String, text: String)]  // 自上而下：盘面/法则/根据
    // G2 六段结构字段（全部可选，有值才显示，无值不占位；confidence 由 G5 填值）
    var mechanism: String? = nil
    var confidence: String? = nil
    var timeRange: String? = nil
    var advice: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(conclusion.scriptConverted)
                .font(.system(size: 15.5, weight: .regular))
                .foregroundStyle(Ky.ink)
                .lineSpacing(KanyuV6.Typography.bodyLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if !links.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(links.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: KanyuV6.Metric.spaceS) {
                            Text(links[i].label.scriptConverted)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(links[i].label == "盘面" ? Ky.qingdai : Ky.gold)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background((links[i].label == "盘面" ? Ky.qingdai : Ky.gold).opacity(KanyuV6.Metric.tintFillOpacity))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                            Text(evidenceLinkText(links[i].text))
                                .font(.caption)
                                .foregroundStyle(Ky.sub)
                                .lineSpacing(KanyuV6.Typography.captionLineSpacing)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Ky.elevated.opacity(0.75))
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            // 六段字段行（结论＋links 之下；机制走典籍原文黑名单同款处理，其余走简繁转换）
            if let mechanism = mechanism, !mechanism.isEmpty {
                fieldRow("作用机制", evidenceLinkText(mechanism))
            }
            if let timeRange = timeRange, !timeRange.isEmpty {
                fieldRow("时间范围", timeRange.scriptConverted)
            }
            if let advice = advice, !advice.isEmpty {
                fieldRow("现实建议", advice.scriptConverted)
            }
            if let confidence = confidence, !confidence.isEmpty {
                fieldRow("可信程度", confidence.scriptConverted)
            }
        }
    }
    private func fieldRow(_ label: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: KanyuV6.Metric.spaceS) {
            Text(label.scriptConverted)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Ky.gold)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(Ky.gold.opacity(KanyuV6.Metric.tintFillOpacity))
                .clipShape(RoundedRectangle(cornerRadius: 4))
            Text(text)
                .font(.caption)
                .foregroundStyle(Ky.sub)
                .lineSpacing(KanyuV6.Typography.captionLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

// MARK: - 宋式章节眉题（左青黛圆角柱＋衬线标题＋发丝线＋右注；663 起大字号换行不截断）
struct KySectionTitle: View {
    let title: String
    var trailing: String = ""
    var body: some View {
        HStack(spacing: KanyuV6.Metric.spaceS) {
            Capsule()
                .fill(Ky.qingdai)
                .frame(width: KanyuV6.Metric.sectionTickWidth,
                       height: KanyuV6.Metric.sectionTickHeight)
            Text(title.scriptConverted)
                .font(KanyuV6.Typography.sectionTitle)
                .foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                // 章节眉题为二级标题，读屏转子按层级跳转
                .accessibilityHeading(.h2)
            Rectangle()
                .fill(Ky.line.opacity(0.9))
                .frame(height: KanyuV6.Metric.hairline)
            if !trailing.isEmpty {
                Text(trailing.scriptConverted)
                    .font(KanyuV6.Typography.caption)
                    .foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// 朱砂印章小记：只用于「落判/落款」语义（回验落判、报告落款），不作普通按钮
struct KySeal: View {
    let text: String
    var body: some View {
        Text(text.scriptConverted)
            .font(.system(size: 13, design: .serif)).fontWeight(.bold)
            .foregroundStyle(Ky.cinnabar)
            .padding(.horizontal, 7).padding(.vertical, KanyuV6.Metric.spaceXS)
            .background(Ky.cinnabar.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(Ky.cinnabar, lineWidth: 1.3))
            .rotationEffect(.degrees(-3))
    }
}

struct KyWorkspaceHeading: View {
    let title: String
    let detail: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            Label(title.scriptConverted, systemImage: icon)
                .font(.system(.title2, design: .serif).weight(.semibold))
                .foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail.scriptConverted)
                .font(KanyuV6.Typography.rowDetail)
                .foregroundStyle(Ky.sub)
                .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, KanyuV6.Metric.spaceS)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        // 工作台页首标题为一级标题，与章节眉题 h2 分层
        .accessibilityHeading(.h1)
    }
}

extension View {
    /// V6 opaque content surface. Frame pacing still requires measurement on target hardware.
    func kyCard() -> some View {
        KanyuV6Card { self }
    }

    /// 浅染内嵌卡（卡片内部二级区块：elevated 三级面＋内圆角令牌＋发丝描边）
    func kySubCard() -> some View {
        self.padding(KanyuV6.Metric.rowGap)
            .background(Ky.elevated)
            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                    .strokeBorder(Ky.line.opacity(0.8), lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false)
            )
    }
}

// MARK: - 663 UI 按钮桥接（662 三级按钮进主界面；与 KyPrimaryButton 同层）

/// 次要动作：elevated 面＋发丝描边（662 KanyuV6SecondaryButton）。
typealias KySecondaryButton = KanyuV6SecondaryButton
/// 三级动作：纯文字，仍 44pt 触控区（662 KanyuV6GhostButton）。
typealias KyGhostButton = KanyuV6GhostButton

/// 整行/整卡点按反馈：0.97 缩放＋settle 弹簧，Reduce Motion 无缩放。
/// 替代 .plain 的无反馈点按（导航行、工具行、筛选胶囊）。
struct KyPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed
                         ? KyV2.pressScale(reduceMotion: reduceMotion) : 1)
            .opacity(enabled
                     ? (configuration.isPressed ? KanyuV6.Metric.pressedOpacity : 1)
                     : KanyuV6.Metric.disabledOpacity)
            .animation(reduceMotion ? nil : KanyuV6.Motion.settle,
                       value: configuration.isPressed)
    }
}

// MARK: - 排盘口径设置（对标文墨天机的安星参数页：口径成套可调，默认值＝现行金标准口径）
enum AppSettings {
    static var baziSect: Int { let v = UserDefaults.standard.integer(forKey: "baziSect"); return v == 1 ? 1 : 2 }
    static var ziweiLeapNext: Bool { UserDefaults.standard.object(forKey: "ziweiLeapNext") as? Bool ?? true }
    static var ziweiLateZiNext: Bool { UserDefaults.standard.bool(forKey: "ziweiLateZiNext") }
}

/// 中文图形日历选择器：内联整月日历＋中文年月标题，替代系统紧凑弹窗（弹窗月名曾跟随设备语言出英文）
struct KyChineseDatePicker: View {
    @Binding var date: Date
    // 静态单例：标题每次 body 求值不再新建 DateFormatter
    private static let titleFmt: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "yyyy年M月d日 EEEE"
        return f
    }()
    private var title: String { Self.titleFmt.string(from: date) }
    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.datePickerTitleGap) {
            Text(title.scriptConverted).font(.subheadline).fontWeight(.semibold).monospacedDigit().foregroundStyle(Ky.ink)
            DatePicker("", selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical).tint(Ky.qingdai)
                .environment(\.locale, Locale(identifier: "zh_CN"))
.labelsHidden()
                .sensoryFeedback(.selection, trigger: date)
        }
    }
}

struct CaliberSettingsView: View {
    @AppStorage("signDateEpoch") private var signDateEpoch: Double = 0
    @AppStorage("signCertDays") private var signCertDays: Int = 365
    @AppStorage("baziSect") private var baziSect = 2
    @AppStorage("ziweiLeapNext") private var ziweiLeapNext = true
    @AppStorage("ziweiLateZiNext") private var ziweiLateZiNext = false
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
                    KySectionTitle(title: "八字口径", trailing: "子平正统")
                    Picker("晚子时归日".scriptConverted, selection: $baziSect) {
                        Text("23 点后算次日".scriptConverted).tag(1)
                        Text("23 点后算当日".scriptConverted).tag(2)
                    }.pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: baziSect)
                    Text("现行金标准盘以晚子时算当日（23:00 后日柱不换、时干按次日五鼠遁推）对拍验证；改口径后盘面随之变化，属预期。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()

                VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
                    KySectionTitle(title: "紫微口径", trailing: "天纪三合派")
                    Toggle("闰月整月归下月".scriptConverted, isOn: $ziweiLeapNext)
                        .tint(Ky.qingdai)
                        .sensoryFeedback(.selection, trigger: ziweiLeapNext)
                    Toggle("晚子时作次日".scriptConverted, isOn: $ziweiLateZiNext)
                        .tint(Ky.qingdai)
                        .sensoryFeedback(.selection, trigger: ziweiLateZiNext)
                    Text("默认：闰月归下月、晚子时作当日，与紫微金标准盘（同源参照）一致。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()

                VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
                    KySectionTitle(title: "签名信息", trailing: "侧载证书提醒")
                    Text("签名日期".scriptConverted).font(.subheadline).fontWeight(.medium).foregroundStyle(Ky.ink)
                    KyChineseDatePicker(date: Binding(
                        get: { signDateEpoch > 0 ? Date(timeIntervalSince1970: signDateEpoch) : Date() },
                        set: { signDateEpoch = $0.timeIntervalSince1970 }))
                    Picker("证书类型".scriptConverted, selection: $signCertDays) {
                        Text("免费证书（7 天）".scriptConverted).tag(7)
                        Text("付费证书（1 年）".scriptConverted).tag(365)
                    }.pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: signCertDays)
                    if signDateEpoch > 0 {
                        let expiry = Date(timeIntervalSince1970: signDateEpoch).addingTimeInterval(Double(signCertDays) * 86400)
                        let remain = Calendar.current.dateComponents([.day], from: Date(), to: expiry).day ?? 0
                        Text("到期日 \(expiry.formatted(date: .abbreviated, time: .omitted))，还剩 \(remain) 天。到期前 7 天起首页会亮提醒：到期后应用打不开是证书问题、不是数据问题，续签覆盖安装即可，数据不丢。".scriptConverted)
                            .font(.caption).foregroundStyle(remain <= 7 ? Ky.cinnabar : Ky.sub)
                    } else {
                        Text("装好应用后在这里记下签名日期，临近到期首页会提醒续签。".scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                    }
                }.kyCard()

                VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
                    KySectionTitle(title: "紫微亮度表", trailing: "58星×12宫")
                    Text("现行：《斗数全书》派亮度（58 星×12 宫全量）。中州派亮度表数据源未核实，不编造，缺位标注在此——宁缺毋假。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 100)
        }
        .background(Ky.bg)
        .navigationTitle(Text("排盘口径设置".scriptConverted))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}
