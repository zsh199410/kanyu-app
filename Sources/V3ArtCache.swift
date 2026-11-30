import UIKit
import ImageIO

/// Asset-catalog lookup is intentionally avoided for large art: bounded downsampled
/// decoding happens off the main actor and cancelled views never receive old images.
actor V3ArtCache {
    static let shared = V3ArtCache()
    private var cache: [String: UIImage] = [:]
    private var order: [String] = []
    private var bytes = 0
    private let limit = 20 * 1024 * 1024
    func image(named name: String) -> UIImage? {
        guard V3AssetIndex.allowed.contains(name) else { return nil }
        if let hit = cache[name] { order.removeAll { $0 == name }; order.append(name); return hit }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "V3Art"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1200, kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        let cost = cg.bytesPerRow * cg.height
        while bytes + cost > limit, let oldest = order.first {
            order.removeFirst()
            if let old = cache.removeValue(forKey: oldest)?.cgImage { bytes -= old.bytesPerRow * old.height }
        }
        let image = UIImage(cgImage: cg)
        if cost <= limit { cache[name] = image; order.append(name); bytes += cost }
        return image
    }
}
enum V3AssetIndex {
    static let allowed: Set<String> = ["lv_home_bazi_repaired", "lv_home_ziwei_repaired", "lv_home_qimen_repaired", "lv_home_fengshui_repaired", "lv_shared_paper", "lv_shared_gold_corner", "lv_shared_cloud", "lv_shared_seal", "lv_shared_divider", "lv_shared_wave", "lv_ziwei_sky", "lv_ziwei_panel_texture", "lv_qimen_background", "lv_bazi_header_redraw", "lv_fengshui_header_redraw", "lv_ziwei_armillary_redraw", "lv_ziwei_palace_center_redraw", "lv_qimen_header_redraw", "lv_shared_wave_redraw",
        "lv_gemini_home_header_bg",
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
        "lv_gemini_home_tools_decor"
    ]
}
