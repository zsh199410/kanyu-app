import UIKit
import ImageIO
import OSLog

/// Asset-catalog lookup is intentionally avoided for large art: bounded downsampled
/// decoding happens off the main actor and cancelled views never receive old images.
actor V3ArtCache {
    static let shared = V3ArtCache()
    private var cache: [String: UIImage] = [:]
    private var order: [String] = []
    private var bytes = 0
    private let limit = 20 * 1024 * 1024
    private let log = Logger(subsystem: "com.kanyu.survey", category: "V3Art")
    func image(named name: String) -> UIImage? {
        // A cancelled view must not enqueue another expensive decode behind current artwork.
        guard !Task.isCancelled else { return nil }
        guard V3AssetIndex.allowed.contains(name) else {
            log.error("Rejected unregistered art: \(name, privacy: .public)")
            return nil
        }
        if let hit = cache[name] { order.removeAll { $0 == name }; order.append(name); return hit }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "V3Art")
            ?? Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Resources/V3Art")
            ?? Bundle.main.url(forResource: name, withExtension: "png"),
              FileManager.default.fileExists(atPath: url.path) else {
            log.error("Missing bundled art: \(name, privacy: .public)")
            return nil
        }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              CGImageSourceGetType(source) as String? == "public.png",
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1200, kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              CGImageSourceGetStatus(source) == .statusComplete else {
            log.error("ImageIO decode failed: \(name, privacy: .public)")
            return nil
        }
        if name.hasPrefix("lv_pro_") { log.notice("Decoded pro art: \(name, privacy: .public)") }
        // A view may have disappeared during the decode. Do not displace
        // useful visible artwork or deliver the obsolete bitmap to that view.
        guard !Task.isCancelled else { return nil }
        let cost = cg.bytesPerRow * cg.height
        let image = UIImage(cgImage: cg)
        guard cost <= limit else { return image }
        while bytes + cost > limit, let oldest = order.first {
            order.removeFirst()
            if let old = cache.removeValue(forKey: oldest)?.cgImage { bytes -= old.bytesPerRow * old.height }
        }
        cache[name] = image; order.append(name); bytes += cost
        return image
    }
}
enum V3AssetIndex {
    static let allowed: Set<String> = ["lv_home_bazi_repaired", "lv_home_ziwei_repaired", "lv_home_qimen_repaired", "lv_home_fengshui_repaired", "lv_shared_paper", "lv_shared_gold_corner", "lv_shared_cloud", "lv_shared_seal", "lv_shared_divider", "lv_shared_wave", "lv_ziwei_sky", "lv_ziwei_panel_texture", "lv_qimen_background", "lv_bazi_header_redraw", "lv_fengshui_header_redraw", "lv_ziwei_armillary_redraw", "lv_ziwei_palace_center_redraw", "lv_qimen_header_redraw", "lv_shared_wave_redraw",
        "lv_gemini_home_header_bg",
        "lv_pro_HeaderHomeLandscape",
        "lv_pro_HomeLotus",
        "lv_pro_HomeCoreZiwei",
        "lv_pro_HomeCoreQimen",
        "lv_pro_MascotDaoistFan",
        "lv_pro_MascotDaoistWriting",
        "lv_pro_HomeFooterWaves",
        "lv_pro_ThemeCaifu",
        "lv_pro_ThemeGuanxi",
        "lv_pro_ThemeHuajie",
        "lv_pro_ThemeShiye",
        "lv_pro_BaziMedallion",
        "lv_pro_ZiweiCosmicPavilion",
        "lv_pro_ZiweiCrane",
        "lv_pro_ZiweiMoonPavilion",
        "lv_pro_QimenMasterDragon",
        "lv_pro_FengshuiCourtyardInterior",
        "lv_pro_FengshuiLuopan",
        "lv_pro_HeaderFengshuiBamboo",
        "lv_gemini_home_card_bazi",
        "lv_gemini_home_card_ziwei",
        "lv_gemini_home_card_qimen",
        "lv_gemini_home_card_fengshui",
        "lv_gemini_home_theme_general",
        "lv_gemini_home_theme_career",
        "lv_gemini_home_theme_wealth",
        "lv_gemini_home_theme_relation",
        "lv_gemini_home_theme_wellness",
        "lv_gemini_home_theme_improvement",
        "lv_gemini_home_ai_sage",
        "lv_gemini_home_fortune_sunrise",
        "lv_gemini_home_gold_pro_badge_bg",
        "lv_gemini_home_xuan_paper_card_bg",
        "lv_gemini_home_shanshui_bottom_decor",
        "lv_gemini_home_avatar_frame",
        "lv_gemini_home_tools_decor",
        // Bazi (12)
        "lv_gemini_bazi_ancient_book_bg",
        "lv_gemini_bazi_dayun_shanshui",
        "lv_gemini_bazi_mingju_daoist",
        "lv_gemini_bazi_scroll_bottom_decor",
        "lv_gemini_bazi_shishen_decor",
        "lv_gemini_bazi_sizhu_frame",
        "lv_gemini_bazi_song_shanshui_banner",
        "lv_gemini_bazi_wuxing_huo",
        "lv_gemini_bazi_wuxing_jin",
        "lv_gemini_bazi_wuxing_mu",
        "lv_gemini_bazi_wuxing_shui",
        "lv_gemini_bazi_wuxing_tu",
        // Ziwei (12)
        "lv_gemini_ziwei_ai_advisor",
        "lv_gemini_ziwei_armillary_header",
        "lv_gemini_ziwei_footer",
        "lv_gemini_ziwei_luck_cycle",
        "lv_gemini_ziwei_orbit_ring_decor",
        "lv_gemini_ziwei_palace_center",
        "lv_gemini_ziwei_star_card_bg",
        "lv_gemini_ziwei_star_corner",
        "lv_gemini_ziwei_star_interpretation",
        "lv_gemini_ziwei_starry_page_bg",
        "lv_gemini_ziwei_stars_decor",
        "lv_muse_ziwei_night_flourish",
        "lv_gemini_ziwei_three_harmony",
        // Qimen (12)
        "lv_gemini_qimen_bronze_card_bg",
        "lv_gemini_qimen_bronze_corner",
        "lv_gemini_qimen_compass_decor",
        "lv_gemini_qimen_dark_bronze_bg",
        "lv_gemini_qimen_footer",
        "lv_gemini_qimen_gold_bagua_decor",
        "lv_gemini_qimen_header_banner",
        "lv_gemini_qimen_hour_fortune",
        "lv_gemini_qimen_nine_grid_frame",
        "lv_gemini_qimen_strategist_daoist",
        "lv_gemini_qimen_strategy_book",
        "lv_gemini_qimen_talisman_decor",
        // Fengshui (12)
        "lv_gemini_fengshui_celadon_card",
        "lv_gemini_fengshui_direction_guide",
        "lv_gemini_fengshui_dragon_vein",
        "lv_gemini_fengshui_floorplan_empty",
        "lv_gemini_fengshui_header_banner",
        "lv_gemini_fengshui_home_env",
        "lv_gemini_fengshui_improvement",
        "lv_gemini_fengshui_landscape_footer",
        "lv_gemini_fengshui_luopan_decor",
        "lv_gemini_fengshui_office_env",
        "lv_gemini_fengshui_page_bg",
        "lv_gemini_fengshui_residence",
        // Shared (8)
        "lv_gemini_shared_bamboo",
        "lv_gemini_shared_cloud",
        "lv_gemini_shared_corner",
        "lv_gemini_shared_crane",
        "lv_gemini_shared_divider",
        "lv_gemini_shared_paper",
        "lv_gemini_shared_pine",
        "lv_gemini_shared_wave",
        // Home chibi (1, whitelisted; placement pending GPT decision)
        "lv_gemini_chibi_guanxing",
        "O01_gilded_frame",
        "O02_vermilion_seal_blank",
        "O03_jade_action_blank",
        "O04_gold_action_blank",
        "O05_celestial_panel_blank",
        "O06_bronze_panel_blank",
        "O07_celestial_ring_decoration",
        "O08_selected_palace_overlay",
        "O09_gold_diamond_rule",
        "O10_paper_grain_tile",
        "R01_home_fan_chibi",
        "R02_home_lotus",
        "R03_home_plum_branch",
        "R04_home_career_peak",
        "R05_ziwei_moon_pavilion",
        "R06_fengshui_interior",
        "R07_cloud_corner_filigree",
        "R08_nine_palace_overlay",
        "R09_eight_direction_ring",
        "R10_twentyfour_mountain_ring",
        "R11_compass_dial_blank",
        "R12_compass_needle",
        "R13_celestial_sparkles",
        "R14_relation_diamond",
        "R15_celestial_inner_halo",
        "R16_pro_badge_outline",
        "R17_bazi_round_landscape",
        "R18_bazi_blank_book_scroll",
        "R19_home_golden_gourd",
        "R20_ziwei_crane_cloudscape",
    ]
}
