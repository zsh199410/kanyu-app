import SwiftUI
import UIKit

struct V3ZiweiPage: View {
    @EnvironmentObject private var people: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var chart: ZiweiChart?
    @State private var owner: Person?
    @State private var selected = 0
    @State private var centerArtwork: UIImage?
    var body: some View {
        V3Page(module: .ziwei) {
            V3Brand(module: .ziwei)
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_ziwei_starry_page_bg").frame(height: 110).clipped().accessibilityHidden(true)
            }
            V3CurrentPersonCard()
            HStack { ForEach([("ziwei.chart", "命盘"), ("ziwei.analysis", "盘面解析"), ("ziwei.year", "流年运势"), ("ziwei.combined", "三术合参")], id: \.0) { id, title in V3RouteButton(id: id) { Text(title).font(.caption).frame(maxWidth: .infinity) } } }
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_ziwei_luck_cycle").frame(height: 64).accessibilityHidden(true)
            }
            if let chart, let person = owner, person == people.currentPerson {
                Text("排盘归属 " + String(person.id.uuidString.prefix(8))).font(.caption2)
                    .accessibilityIdentifier("locked.ziwei.result.owner").accessibilityValue(person.id.uuidString)
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_shared_cloud").frame(height: 48).accessibilityHidden(true)
                }
                V3ZiweiCircle(chart: chart, selected: $selected, centerArtwork: centerArtwork)
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_shared_crane").frame(height: 48).accessibilityHidden(true)
                }
                palaceDetail(chart)
                V3Heading(title: "三方四正")
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_ziwei_three_harmony").frame(height: 64).accessibilityHidden(true)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 220 : 130))], spacing: 8) {
                    ForEach([0, 4, 8, 6], id: \.self) { offset in
                        let index = (selected + offset) % 12
                        Button { selected = index } label: { V3Panel { VStack(alignment: .leading, spacing: 6) { Text(chart.palaces[index].name + "宫").font(V5Typography.song(.headline)); Text(stars(chart.palaces[index].majors)).font(.caption) }
                            .background {
                                if !typeSize.isAccessibilitySize {
                                    V3Art(name: "lv_gemini_ziwei_star_card_bg").opacity(0.3).accessibilityHidden(true)
                                }
                            }
                        } }
                            .buttonStyle(.plain).accessibilityIdentifier("locked.ziwei.triad.\(offset)")
                    }
                }
                V3Panel { HStack(alignment: .top, spacing: 10) { VStack(alignment: .leading, spacing: 8) { Text("白话解读").font(V5Typography.song(.title3, emphasis: true)); Text("当前选中\(chart.palaces[selected].name)宫。主辅星、四化及对宫应合并参考，不以单星作保证性预测。").font(.subheadline); NavigationLink("进入原有专业解读与传统方盘") { ZiweiHomeView().id(people.currentPerson) } }; if !typeSize.isAccessibilitySize { V3Art(name: "lv_gemini_ziwei_star_interpretation").frame(width: 104, height: 104).accessibilityHidden(true) } } }
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_ziwei_ai_advisor").frame(height: 56).accessibilityHidden(true)
                }
                HStack { V3RouteButton(id: "ziwei.ai") { V3Panel { Text("AI 智能解读").font(.caption) } }; V3RouteButton(id: "ziwei.report") { V3Panel { Text("命书与导出").font(.caption) } } }
            } else if people.currentPerson != nil { ProgressView("正在安置真实十二宫星曜").frame(minHeight: 120) }
            NavigationLink("传统方盘与完整专业工作台") { ZiweiHomeView().id(people.currentPerson) }.frame(minHeight: 48).accessibilityIdentifier("locked.ziwei.square")
            if !typeSize.isAccessibilitySize {
                HStack { Spacer(minLength: 0); V3Art(name: "lv_gemini_ziwei_star_corner").frame(width: 48, height: 48).accessibilityHidden(true) }
            }
            V3ModuleEntries(screen: "ziwei")
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_ziwei_footer").frame(height: 64).accessibilityHidden(true)
            }
        }.accessibilityIdentifier("locked.ziwei.page")
            .task(id: people.currentPerson) {
                chart = nil; owner = nil; centerArtwork = nil
                guard let person = people.currentPerson else { return }
                let value = await V3ChartWorker.shared.ziwei(person)
                guard !Task.isCancelled, people.currentPerson == person else { return }
                // Decode the pinned decorative art before revealing the chart, not on a second view task.
                let artwork = await V3ArtCache.shared.image(named: "lv_gemini_ziwei_palace_center")
                guard !Task.isCancelled, people.currentPerson == person else { return }
                centerArtwork = artwork
                selected = value.mingGong; owner = person; chart = value
            }
    }
    private func palaceDetail(_ chart: ZiweiChart) -> some View {
        let palace = chart.palaces[selected]
        return V3Panel {
            VStack(alignment: .leading, spacing: 9) {
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_ziwei_stars_decor").frame(height: 40).accessibilityHidden(true)
                }
                Text(palace.name + "宫详解").font(V5Typography.song(.title2, emphasis: true))
                Divider().overlay(V3Module.ziwei.gold.opacity(0.3))
                Text("主星　" + stars(palace.majors))
                Text("辅星　" + stars(palace.minors))
                Text("宫位　\(palace.stem)\(ZiweiCore.DZ[palace.branch])\(palace.isBody ? " · 身宫" : "")")
                Text("五行局　" + chart.juName)
                if let first = palace.decadal.first, let last = palace.decadal.last { Text("大限　\(first)至\(last)岁") }
            }.font(.subheadline)
        }.accessibilityIdentifier("locked.ziwei.palace_detail")
    }
    private func stars(_ stars: [(star: String, mutagen: String?)]) -> String {
        stars.isEmpty ? "无，结合对宫参考" : stars.map { $0.star + ($0.mutagen.map { "（\($0)）" } ?? "") }.joined(separator: "、")
    }
}
struct V3ZiweiCircle: View {
    let chart: ZiweiChart
    @Binding var selected: Int
    var centerArtwork: UIImage? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 6) { ForEach(chart.palaces, id: \.branch) { palace in choice(palace).frame(maxWidth: .infinity, alignment: .leading) } }
        } else {
            GeometryReader { geo in
                let side = min(geo.size.width, 440.0)
                let radius = side * 0.39
                let center = CGPoint(x: geo.size.width / 2, y: side / 2)
                ZStack {
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_ziwei_orbit_ring_decor").frame(width: side * 0.98, height: side * 0.98).opacity(0.6).accessibilityHidden(true).position(center)
                    }
                    Circle().stroke(V3Module.ziwei.gold, lineWidth: 1).frame(width: side * 0.98, height: side * 0.98).position(center)
                    Circle().stroke(V3Module.ziwei.gold.opacity(0.65), lineWidth: 0.7).frame(width: side * 0.56, height: side * 0.56).position(center)
                    Group {
                        if let centerArtwork {
                            Image(uiImage: centerArtwork).resizable().scaledToFit()
                                .accessibilityLabel("星空亭台装饰")
                                .accessibilityIdentifier("locked.ziwei.center_art")
                        } else {
                            Text("插画暂不可用").font(.caption2)
                                .accessibilityIdentifier("locked.ziwei.center_art_unavailable")
                        }
                    }.frame(width: side * 0.48, height: side * 0.48)
                        .clipShape(Circle()).position(center)
                        .allowsHitTesting(false)
                    ForEach(chart.palaces, id: \.branch) { palace in
                        let angle = Double(palace.branch - chart.mingGong) * .pi / 6 - .pi / 2
                        choice(palace).frame(width: side * 0.22, height: side * 0.17)
                            .position(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
                    }
                }
            }.frame(height: 360)
        }
    }
    private func choice(_ palace: ZiweiPalace) -> some View {
        Button { selected = palace.branch } label: {
            VStack(spacing: 2) {
                Text(palace.name + "宫").font(V5Typography.song(.caption, emphasis: true))
                Text(palace.majors.isEmpty ? "无主星" : palace.majors.map(\.star).joined(separator: "·")).font(.caption2).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            }.padding(3).frame(maxWidth: .infinity, minHeight: 48)
                .background(selected == palace.branch ? V3Module.ziwei.gold.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 9))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("locked.ziwei.palace.\(palace.branch)")
            .accessibilityAddTraits(selected == palace.branch ? .isSelected : [])
    }
}
