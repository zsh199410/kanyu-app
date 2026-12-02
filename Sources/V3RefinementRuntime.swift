import SwiftUI
import UIKit

// Presentation-only candidates; preserve real routes and data.
enum V3RefinementAsset: String, CaseIterable {
    case o01 = "O01_gilded_frame"
    case o02 = "O02_vermilion_seal_blank"
    case o03 = "O03_jade_action_blank"
    case o04 = "O04_gold_action_blank"
    case o05 = "O05_celestial_panel_blank"
    case o06 = "O06_bronze_panel_blank"
    case o07 = "O07_celestial_ring_decoration"
    case o08 = "O08_selected_palace_overlay"
    case o09 = "O09_gold_diamond_rule"
    case o10 = "O10_paper_grain_tile"
    case r01 = "R01_home_fan_chibi"
    case r02 = "R02_home_lotus"
    case r03 = "R03_home_plum_branch"
    case r04 = "R04_home_career_peak"
    case r05 = "R05_ziwei_moon_pavilion"
    case r06 = "R06_fengshui_interior"
    case r07 = "R07_cloud_corner_filigree"
    case r08 = "R08_nine_palace_overlay"
    case r09 = "R09_eight_direction_ring"
    case r10 = "R10_twentyfour_mountain_ring"
    case r11 = "R11_compass_dial_blank"
    case r12 = "R12_compass_needle"
    case r13 = "R13_celestial_sparkles"
    case r14 = "R14_relation_diamond"
    case r15 = "R15_celestial_inner_halo"
    case r16 = "R16_pro_badge_outline"
    case r17 = "R17_bazi_round_landscape"
    case r18 = "R18_bazi_blank_book_scroll"
    case r19 = "R19_home_golden_gourd"
    case r20 = "R20_ziwei_crane_cloudscape"
    func image(in bundle: Bundle = .main) -> UIImage? {
        for directory in ["V3Art", "Resources/V3Art", nil] as [String?] {
            if let url = bundle.url(forResource: rawValue, withExtension: "png", subdirectory: directory), let image = UIImage(contentsOfFile: url.path) { return image }
        }
        return UIImage(named: rawValue, in: bundle, compatibleWith: nil)
    }
    static func missing(in bundle: Bundle = .main) -> [String] {
        allCases.filter { $0.image(in: bundle) == nil }.map(\.rawValue)
    }
}
struct V3RefinementIllustration: View {
    let asset: V3RefinementAsset
    var width: CGFloat = 64
    var height: CGFloat = 64
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if !typeSize.isAccessibilitySize, let image = asset.image() {
            Image(uiImage: image).resizable().scaledToFit()
                .frame(width: width, height: height)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
struct V3RefinementIllustratedRow<Content: View>: View {
    let asset: V3RefinementAsset
    var artWidth: CGFloat = 72
    @ViewBuilder let content: () -> Content
    var body: some View {
        HStack(spacing: 8) {
            content().frame(maxWidth: .infinity, alignment: .leading)
            V3RefinementIllustration(asset: asset, width: artWidth, height: artWidth)
        }.frame(minHeight: 44)
    }
}
