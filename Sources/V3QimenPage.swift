import SwiftUI

struct V3QimenPage: View {
    @State private var date = Date()
    @State private var chart: QimenEngine.Chart?
    @State private var selected = 5
    @Environment(\.dynamicTypeSize) private var typeSize
    private let order = [4, 9, 2, 3, 5, 7, 8, 1, 6]
    private let palaceNames = [1: "坎一宫", 2: "坤二宫", 3: "震三宫", 4: "巽四宫", 5: "中五宫", 6: "乾六宫", 7: "兑七宫", 8: "艮八宫", 9: "离九宫"]
    private var palaceRows: [[Int]] {
        let columns = typeSize.isAccessibilitySize ? 1 : 3
        return stride(from: 0, to: order.count, by: columns).map { start in
            Array(order[start..<min(start + columns, order.count)])
        }
    }
    var body: some View {
        V3Page(module: .qimen, scrollID: "locked.qimen.page") {
            V3Brand(module: .qimen)
            V3CurrentPersonCard()
            V3Panel {
                VStack(alignment: .leading, spacing: 8) {
                    DatePicker("日期时辰", selection: $date)
                        .datePickerStyle(.compact)
                        // The official Qimen page has a fixed bronze surface.
                        .environment(\.colorScheme, .dark)
                        .foregroundStyle(V3Module.qimen.ink)
                        .tint(V3Module.qimen.ink)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                        .environment(\.timeZone, TimeZone(secondsFromGMT: 28800)!)
                        .accessibilityIdentifier("locked.qimen.time")
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_qimen_hour_fortune").frame(height: 48).accessibilityHidden(true)
                    }
                }
            }
            if let chart {
                V3Panel {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(chart.lunarText).font(.caption)
                        Text("\(chart.yang ? "阳遁" : "阴遁")\(chart.ju)局 · \(chart.sanyuan)")
                            .font(V5Typography.song(.title3, emphasis: true))
                        Text("值符 \(chart.zhiFuStar) · 值使 \(chart.zhiShiDoor)").font(.subheadline)
                    }
                    // The ornate border reaches 24pt from either edge.
                    // V3Panel already supplies 9pt; reserve another 16pt locally.
                    .padding(.horizontal, 16)
                    .padding(.vertical, 3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(spacing: 5) {
                    if !typeSize.isAccessibilitySize {
                        Text("南").font(V5Typography.song(.caption, emphasis: true))
                            .foregroundStyle(V3Module.qimen.gold)
                    }
                    // Nine fixed palaces are small enough to realize eagerly. Keep the
                    // whole board in the accessibility tree even below the viewport.
                    VStack(spacing: 3) {
                        ForEach(palaceRows, id: \.self) { row in
                            HStack(alignment: .top, spacing: 3) {
                                ForEach(row, id: \.self) { index in
                                    Button { selected = index } label: {
                                        V3Panel {
                                            VStack(alignment: .center, spacing: 5) {
                                                Text(palaceNames[index] ?? "\(index)宫").font(.caption2.weight(.semibold))
                                                    .foregroundStyle(V3Module.qimen.gold)
                                                if let palace = chart.palaces[index] {
                                                    Text([palace.god, palace.star].compactMap { $0 }.joined(separator: " · ")).font(.caption)
                                                    Text(palace.door ?? "中宫").font(V5Typography.song(.title3, emphasis: true))
                                                    Text("\(palace.tianStem ?? "—") / \(palace.diStem)").font(.caption)
                                                }
                                            }.frame(maxWidth: .infinity, minHeight: 82, alignment: .center)
                                            .multilineTextAlignment(.center)
                                            .background {
                                                if !typeSize.isAccessibilitySize {
                                                    GeometryReader { geometry in
                                                        V3Art(name: "lv_gemini_qimen_bronze_card_bg", fill: true)
                                                            .frame(width: geometry.size.width, height: geometry.size.height)
                                                            .clipped().opacity(0.35)
                                                    }.allowsHitTesting(false).accessibilityHidden(true)
                                                }
                                            }
                                        }
                                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected == index ? V3Module.qimen.gold : .clear, lineWidth: 2).allowsHitTesting(false).accessibilityHidden(true))
                                        .contentShape(Rectangle())
                                    }.buttonStyle(.plain).accessibilityIdentifier("locked.qimen.cell.\(index)").accessibilityAddTraits(selected == index ? .isSelected : [])
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    if !typeSize.isAccessibilitySize {
                        Text("北").font(V5Typography.song(.caption, emphasis: true))
                            .foregroundStyle(V3Module.qimen.gold)
                    }
                }
                .padding(.horizontal, typeSize.isAccessibilitySize ? 6 : 15)
                .padding(.vertical, 6)
                .overlay(alignment: .leading) {
                    if !typeSize.isAccessibilitySize {
                        Text("东").font(V5Typography.song(.caption, emphasis: true)).foregroundStyle(V3Module.qimen.gold).allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                .overlay(alignment: .trailing) {
                    if !typeSize.isAccessibilitySize {
                        Text("西").font(V5Typography.song(.caption, emphasis: true)).foregroundStyle(V3Module.qimen.gold).allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                .background {
                    if !typeSize.isAccessibilitySize {
                        GeometryReader { geometry in
                            V3Art(name: "lv_gemini_qimen_nine_grid_frame", fill: true)
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .clipped().opacity(0.5)
                        }.allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                if let palace = chart.palaces[selected] { V3Panel { VStack(alignment: .leading, spacing: 8) { if !typeSize.isAccessibilitySize { V3Art(name: "lv_gemini_qimen_gold_bagua_decor").frame(maxWidth: .infinity, minHeight: 64, maxHeight: 64).accessibilityHidden(true) }; Text("\(selected)宫 · 宫位详解").font(V5Typography.song(.title3)); Text("天盘 \(palace.tianStem ?? "无") · 地盘 \(palace.diStem)"); Text("八门 \(palace.door ?? "无") · 九星 \(palace.star ?? "无") · 八神 \(palace.god ?? "无")"); Text("当前为拆补法、坤二寄宫；其他专业口径及完整格局仍在原工作台选择。").font(.caption) } } }
                V3VisualPair {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 6) {
                            V3Heading(title: "用事参考")
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_gemini_qimen_strategist_daoist").frame(height: 72).accessibilityHidden(true)
                            }
                            Text("依当前所选时辰和宫位查阅。").font(.caption)
                        }
                    }
                } trailing: {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 6) {
                            V3Heading(title: "专业工作台")
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_gemini_qimen_strategy_book").frame(height: 72).accessibilityHidden(true)
                            }
                            Text("保留原有格局与专业口径入口。").font(.caption)
                        }
                    }
                }
            } else { ProgressView("正在按所选日期起局").frame(minHeight: 100) }
            NavigationLink("完整奇门专业工作台") { QimenHomeView() }.frame(minHeight: 48)
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_qimen_talisman_decor").frame(height: 56).accessibilityHidden(true)
            }
            V3RouteButton(id: "qimen.prompt") { V3Panel { Text("生成奇门 AI 提示词") } }
            V3ModuleEntries(screen: "qimen")
            if !typeSize.isAccessibilitySize {
                HStack { Spacer(minLength: 0); V3Art(name: "lv_gemini_qimen_bronze_corner").frame(width: 48, height: 48).accessibilityHidden(true) }
                V3Art(name: "lv_gemini_shared_wave").frame(height: 40).accessibilityHidden(true)
                V3Art(name: "lv_gemini_qimen_footer").frame(height: 64).accessibilityHidden(true)
            }
            Text("传统用事参考，不保证决策结果。").font(.caption2)
        }
            .task(id: date) {
                chart = nil
                let requested = date
                let value = await V3ChartWorker.shared.qimen(requested)
                guard !Task.isCancelled, requested == date else { return }
                chart = value
            }
    }
}
