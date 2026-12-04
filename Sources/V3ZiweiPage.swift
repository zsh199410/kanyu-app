import SwiftUI
import UIKit

// The engine keeps its canonical palace names; normalize only the V3 presentation.
private extension ZiweiPalace {
    var v3DisplayName: String { name.hasSuffix("宫") ? name : name + "宫" }
}

struct V3ZiweiPage: View {
    @EnvironmentObject private var people: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var chart: ZiweiChart?
    @State private var owner: Person?
    @State private var selected = 0
    @State private var centerArtwork: UIImage?
    @State private var professionalReading = false
    var body: some View {
        V3Page(module: .ziwei, scrollID: "locked.ziwei.page") {
            V3Brand(module: .ziwei)
            V3CurrentPersonCard()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 2 : 4), spacing: 4) {
                ForEach([("ziwei.chart", "命盘"), ("ziwei.analysis", "盘面解析"), ("ziwei.year", "流年运势"), ("ziwei.combined", "三术合参")], id: \.0) { id, title in
                    V3RouteButton(id: id) {
                        Text(title).font(.caption2.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background { V3GildedSurface(module: .ziwei, radius: 9) }
                    }
                }
            }
            if let chart, let person = owner, person == people.currentPerson {
                Text("排盘归属 " + String(person.id.uuidString.prefix(8))).font(.caption2)
                    .accessibilityIdentifier("locked.ziwei.result.owner").accessibilityValue(person.id.uuidString)
                V3VisualPair(leadingRatio: 0.66) {
                    V3ZiweiCircle(chart: chart, selected: $selected, centerArtwork: centerArtwork)
                        .background {
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_gemini_ziwei_starry_page_bg", fill: true)
                                    .clipped().opacity(0.7)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } trailing: {
                    palaceDetail(chart)
                }
                V3Heading(title: "三方四正")
                V3VisualPair(leadingRatio: 0.52) {
                V3Panel {
                    V3RelationshipDiagram(
                        nodes: [0, 4, 8, 6].map { offset in
                            let index = (selected + offset) % 12
                            return V3RelationshipNode(id: index, title: chart.palaces[index].v3DisplayName,
                                subtitle: chart.palaces[index].majors.map(\.star).joined(separator: "·"))
                        },
                        edges: [4, 8, 6].map { (selected, (selected + $0) % 12) },
                        selected: selected,
                        select: { selected = $0 }
                    )
                }
                } trailing: {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 8) {
                            V3Heading(title: "格局要点")
                            ForEach([0, 4, 8, 6], id: \.self) { offset in
                                let palace = chart.palaces[(selected + offset) % 12]
                                V3DataLine(title: palace.v3DisplayName, value: stars(palace.majors), symbol: "star")
                            }
                            Text("以上为实际联动宫位，格局需结合完整专业盘判断。").font(.caption2)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 220 : 130))], spacing: 8) {
                    ForEach([0, 4, 8, 6], id: \.self) { offset in
                        let index = (selected + offset) % 12
                        Button { selected = index } label: { V3Panel { VStack(alignment: .leading, spacing: 6) { Text(chart.palaces[index].v3DisplayName).font(V5Typography.song(.headline)); Text(stars(chart.palaces[index].majors)).font(.caption) }
                            .background {
                                if !typeSize.isAccessibilitySize {
                                    V3Art(name: "lv_gemini_ziwei_star_card_bg").opacity(0.3).accessibilityHidden(true)
                                }
                            }
                        } }
                            .buttonStyle(.plain).accessibilityIdentifier("locked.ziwei.triad.\(offset)")
                    }
                }
                V3Panel {
                    VStack(alignment: .leading, spacing: 8) {
                        V3Heading(title: "白话解读")
                        Picker("解读方式", selection: $professionalReading) {
                            Text("白话版").tag(false)
                            Text("专业版").tag(true)
                        }.pickerStyle(.segmented).accessibilityIdentifier("locked.ziwei.reading.mode")
                        HStack(alignment: .top, spacing: 8) {
                            VStack(alignment: .leading, spacing: 6) {
                                let palace = chart.palaces[selected]
                                if professionalReading {
                                    V3DataLine(title: "主星", value: stars(palace.majors))
                                    V3DataLine(title: "辅星", value: stars(palace.minors))
                                    V3DataLine(title: "五行局", value: chart.juName)
                                } else {
                                    Text("你选中的是" + palace.v3DisplayName + "。主星：" + stars(palace.majors) + "。").font(.subheadline)
                                    Text("应把这一宫与对宫、其他联动宫位一起理解，不能仅凭一颗星判断吉凶。").font(.caption)
                                }
                                NavigationLink("进入原有专业解读与传统方盘") { ZiweiHomeView().id(people.currentPerson) }
                                    .frame(minHeight: 44)
                            }
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "R05_ziwei_moon_pavilion").frame(width: 82, height: 104)
                            }
                        }
                    }
                }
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
                V3Art(name: "R20_ziwei_crane_cloudscape").frame(height: 64).accessibilityHidden(true)
            }
        }
            .task(id: people.currentPerson) {
                chart = nil; owner = nil; centerArtwork = nil
                guard let person = people.currentPerson else { return }
                let value = await V3ChartWorker.shared.ziwei(person)
                guard !Task.isCancelled, people.currentPerson == person else { return }
                // Decode the pinned decorative art before revealing the chart, not on a second view task.
                let artwork = await V3ArtCache.shared.image(named: "R05_ziwei_moon_pavilion")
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
                    V3Art(name: "lv_muse_ziwei_night_flourish").frame(height: 36).accessibilityHidden(true)
                }
                Text(palace.v3DisplayName + "详解").font(V5Typography.song(.headline, emphasis: true))
                V3GoldRule(color: V3Module.ziwei.gold)
                V3DataLine(title: "主星", value: stars(palace.majors), symbol: "star")
                V3DataLine(title: "辅星", value: stars(palace.minors), symbol: "sparkles")
                let transformations = (palace.majors + palace.minors).compactMap { item in item.mutagen.map { item.star + "（" + $0 + "）" } }
                V3DataLine(title: "四化", value: transformations.isEmpty ? "本宫未显示四化" : transformations.joined(separator: "、"), symbol: "flame")
                V3DataLine(title: "宫位", value: "\(palace.stem)\(ZiweiCore.DZ[palace.branch])\(palace.isBody ? " · 身宫" : "")")
                V3DataLine(title: "五行局", value: chart.juName)
                if let first = palace.decadal.first, let last = palace.decadal.last {
                    V3DataLine(title: "大限", value: "\(first)至\(last)岁")
                }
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
                let center = CGPoint(x: geo.size.width / 2, y: side / 2)
                ZStack {
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_ziwei_orbit_ring_decor").frame(width: side * 0.98, height: side * 0.98).opacity(0.6).accessibilityHidden(true).position(center)
                    }
                    V3Art(name: "R13_celestial_sparkles").frame(width: side, height: side).opacity(0.65).position(center)
                    V3Art(name: "O07_celestial_ring_decoration").frame(width: side, height: side).position(center)
                    V3CelestialRingDecoration().frame(width: side, height: side).position(center)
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
                    V3Art(name: "R15_celestial_inner_halo").frame(width: side, height: side).position(center)
                    ForEach(chart.palaces, id: \.branch) { palace in
                        let angle = Double(palace.branch - chart.mingGong) * .pi / 6 - .pi / 2
                        sectorChoice(palace, angle: angle, side: side)
                            .position(center)
                    }
                }
            }.aspectRatio(1, contentMode: .fit)
        }
    }
    private func sectorChoice(_ palace: ZiweiPalace, angle: Double, side: CGFloat) -> some View {
        let active = selected == palace.branch
        let sector = V3PalaceSector(angle: angle)
        // Keep the text inside the wheel, including the extreme left/right sectors.
        // The annular selection geometry and star data remain unchanged.
        let labelWidth = side * 0.24
        let edgeInset = side * 0.045
        let labelMinX = labelWidth / 2 + edgeInset
        let labelMaxX = side - labelMinX
        let labelX = min(labelMaxX, max(labelMinX, side * 0.5 + side * 0.38 * CGFloat(cos(angle))))
        return Button { selected = palace.branch } label: {
            ZStack {
                V3CelestialSelection(shape: sector, selected: active)
                if active {
                    V3Art(name: "O08_selected_palace_overlay")
                        .frame(width: side, height: side)
                        .rotationEffect(.radians(angle + .pi / 2))
                        .mask(sector)
                        .opacity(0.45)
                }
                VStack(spacing: 1) {
                    Text(palace.v3DisplayName)
                        .font(.system(size: max(9, min(14, side * 0.052)), weight: .semibold, design: .serif))
                    Text(palace.majors.isEmpty ? "无主星" : palace.majors.map(\.star).joined(separator: "·"))
                        .font(.system(size: max(8, min(12, side * 0.044))))
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                .frame(width: labelWidth)
                .position(x: labelX,
                          y: side * 0.5 + side * 0.38 * CGFloat(sin(angle)))
                .allowsHitTesting(false)
            }
            .frame(width: side, height: side)
            .contentShape(sector)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(palace.v3DisplayName + "，" + (palace.majors.isEmpty ? "无主星" : palace.majors.map(\.star).joined(separator: "、")))
        .accessibilityIdentifier("locked.ziwei.palace.\(palace.branch)")
        .accessibilityAddTraits(active ? .isSelected : [])
    }
    private func choice(_ palace: ZiweiPalace) -> some View {
        Button { selected = palace.branch } label: {
            VStack(spacing: 2) {
                Text(palace.v3DisplayName).font(V5Typography.song(.caption, emphasis: true))
                Text(palace.majors.isEmpty ? "无主星" : palace.majors.map(\.star).joined(separator: "·")).font(.caption2).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            }.padding(3).frame(maxWidth: .infinity, minHeight: 48)
                .background(selected == palace.branch ? V3Module.ziwei.gold.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 9))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("locked.ziwei.palace.\(palace.branch)")
            .accessibilityAddTraits(selected == palace.branch ? .isSelected : [])
    }
}


/// Native annular hit region; real chart text remains separate from artwork.
/// Twelve adjacent sectors share exact angular boundaries.
private struct V3PalaceSector: Shape {
    let angle: Double
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let start = Angle(radians: angle - .pi / 12)
        let end = Angle(radians: angle + .pi / 12)
        var p = Path()
        p.addArc(center: center, radius: side * 0.49, startAngle: start, endAngle: end, clockwise: false)
        p.addArc(center: center, radius: side * 0.28, startAngle: end, endAngle: start, clockwise: true)
        p.closeSubpath()
        return p
    }
}
