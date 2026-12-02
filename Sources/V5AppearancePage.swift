import SwiftUI

struct V5AppearancePage: View {
    private var selected: V5Theme { V5ThemeStore.shared.theme }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                V5ArtHeader(eyebrow: "四时外观 · 随心切换", title: "四境同源", subtitle: "一份真实命盘，四种东方意境。切换外观不会更改档案或测算口径。")
                Text(V5ArtworkRegistry.usesCompleteCandidateSet ? "新版四主题候选素材已接入 · 待视觉验收" : "当前使用原有主题资源 · 新版素材尚未完整接入")
                    .font(.caption).foregroundStyle(.secondary)
                NavigationLink {
                    V3ThemeArtworkInspectionPage(theme: selected)
                } label: {
                    Label("查看当前主题全部 15 项素材", systemImage: "photo.on.rectangle.angled")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                ForEach(V5Theme.allCases) { theme in
                    Button { V5Motion.selectionFeedback();V5ThemeStore.shared.select(theme) } label: {
                        preview(theme)
                    }.buttonStyle(.plain)
                        .accessibilityLabel(theme.title)
                        .accessibilityAddTraits(theme == selected ? .isSelected : [])
                }
            }.padding(V5Metric.page)
        }.background { V5SceneBackground() }.foregroundStyle(V5Palette.color(V5Palette.current.ink))
            .navigationTitle("四时外观").navigationBarTitleDisplayMode(.inline)
    }
    private func preview(_ theme: V5Theme) -> some View {
        let p = theme.palette
        return VStack(alignment: .leading, spacing: 16) {
            ZStack(alignment: .bottomLeading) {
                V5Palette.color(p.paper)
                V5ArtworkLayer(role: .texture, theme: theme) { texture in
                    Image(uiImage: texture).resizable(resizingMode: .tile).opacity(0.14)
                }
                V5ArtworkLayer(role: .landscape, theme: theme) { scene in Image(uiImage: scene).resizable().scaledToFill() }
            }.frame(height: 110).clipped().accessibilityHidden(true)
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(theme.title).font(V5Typography.section)
                    Text(description(theme)).font(.subheadline).foregroundStyle(V5Palette.color(p.secondary))
                }
                Spacer(minLength: 0)
                Image(systemName: selected == theme ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundStyle(V5Palette.color(p.accent)).accessibilityHidden(true)
            }.padding(.horizontal, 20).padding(.bottom, 20)
        }.frame(maxWidth: .infinity, minHeight: V5Metric.target, alignment: .leading)
            .foregroundStyle(V5Palette.color(p.ink)).background(V5Palette.color(p.surface))
            .clipShape(RoundedRectangle(cornerRadius: theme == .collection ? 12 : 24))
            .overlay(RoundedRectangle(cornerRadius: theme == .collection ? 12 : 24).stroke(V5Palette.color(p.ornament), lineWidth: selected == theme ? 1.5 : 0.6))
    }
    private func description(_ theme: V5Theme) -> String {
        switch theme {
        case .song: return "宋纸青黛 · 山水雅卷"
        case .night: return "玄夜星河 · 金色天仪"
        case .celadon: return "白玉流光 · 青瓷云水"
        case .collection: return "玄黑锦纹 · 朱漆金册"
        }
    }
}

private struct V3ThemeArtworkInspectionPage: View {
    let theme: V5Theme
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(V5ArtworkRegistry.usesCompleteCandidateSet ? "新候选素材 · 未完成视觉验收" : "原有主题素材 · 新候选尚未接入")
                    .font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 142))], spacing: 10) {
                    ForEach(V5ArtworkRole.allCases, id: \.rawValue) { role in
                        VStack(spacing: 6) {
                            V5ArtworkLayer(role: role, theme: theme) { image in
                                Image(uiImage: image).resizable().scaledToFit()
                            }.frame(height: 118)
                            Text(role.rawValue).font(.caption).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 152)
                        .padding(8)
                        .background(V5Palette.color(theme.palette.surface), in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("theme.artwork." + role.rawValue)
                    }
                }
            }.padding(V5Metric.page)
        }
        .navigationTitle(theme.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
