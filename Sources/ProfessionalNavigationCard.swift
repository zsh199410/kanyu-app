import SwiftUI

/// Common Song-paper navigation label. Destination stays in the native NavigationLink.
struct ProfessionalNavigationCard: View {
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.medium))
                .foregroundStyle(Ky.qingdai)
                .frame(width: 44, height: 44)
                .background(Ky.elevated, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(KanyuV6.Typography.cardTitle).foregroundStyle(Ky.ink)
                Text(subtitle).font(.subheadline).foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                .foregroundStyle(Ky.sub).accessibilityHidden(true)
        }
        .padding(12)
        .frame(minHeight: KyV6.minTapTarget)
        .background(Ky.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Ky.line, lineWidth: 0.7).allowsHitTesting(false))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
