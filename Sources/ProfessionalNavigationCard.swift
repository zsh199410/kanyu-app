import SwiftUI

/// Common Song-paper navigation label. Destination stays in the native NavigationLink.
/// 662 UI: tokenized radius/padding/shadow, 44pt icon well, staggered
/// entrance (Reduce Motion safe), Dynamic Type never truncates.
struct ProfessionalNavigationCard: View {
    let title: String
    let subtitle: String
    let symbol: String
    var staggerIndex: Int = 0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .center, spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: symbol)
                .font(.title3.weight(.medium))
                .foregroundStyle(Ky.qingdai)
                .frame(width: 44, height: 44)
                .background(Ky.elevated,
                            in: RoundedRectangle(
                                cornerRadius: KanyuV6.Metric.innerRadius,
                                style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                Text(title).font(KanyuV6.Typography.cardTitle)
                    .foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle).font(KanyuV6.Typography.rowDetail)
                    .foregroundStyle(Ky.sub).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Ky.sub).accessibilityHidden(true)
        }
        .padding(KanyuV6.Metric.cardInset)
        .frame(minHeight: 72)
        .background(Ky.card,
                    in: RoundedRectangle(
                        cornerRadius: KanyuV6.Metric.cardRadius,
                        style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius,
                                  style: .continuous)
            .strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline)
            .allowsHitTesting(false))
        .shadow(color: .black.opacity(scheme == .dark ? 0.28 : 0.06),
                radius: KanyuV6.Metric.cardShadowRadius,
                y: KanyuV6.Metric.cardShadowY)
        .contentShape(RoundedRectangle(
            cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
        .kyStagger(staggerIndex)
    }
}
