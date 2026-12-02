import SwiftUI
import UIKit

/// Approved layers are independent files: never extract text or data from a concept screenshot.
enum V5ArtworkRole: String, CaseIterable {
    case landscape, emblem, personObject = "person-object", bookCoverArt = "book-cover-art", texture, flourish
    case bazi = "glyph-bazi", ziwei = "glyph-ziwei", palm = "glyph-palm", face = "glyph-face", survey = "glyph-survey"
    case navHome = "nav-home", navMeasure = "nav-measure", navReports = "nav-reports", navProfiles = "nav-profiles"
    var displayPixelSize: Int {
        switch self {
        case .landscape: return 2048
        case .bookCoverArt: return 1600
        case .personObject: return 1200
        // Preserve the authored emblem and flourish resolution for 3x poster
        // rasterization and large native ornaments, rather than upscaling thumbnails.
        case .emblem, .texture: return 512
        case .flourish: return 1200
        case .bazi, .ziwei, .palm, .face, .survey: return 256
        case .navHome, .navMeasure, .navReports, .navProfiles: return 192
        }
    }
    func name(for theme: V5Theme) -> String { "v5-\(theme.rawValue)-\(rawValue)" }
}
enum V5ArtworkRegistry {
    @MainActor static func tabImage(_ role: V5ArtworkRole) -> UIImage? {
        let theme = V5ThemeStore.shared.theme
        guard let original = image(role, theme: theme) else { return nil }
        let size = CGSize(width: 28, height: 28)
        let format = UIGraphicsImageRendererFormat();format.opaque = false;format.preferredRange = .standard
        let thumbnail = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let scale = min(size.width/original.size.width, size.height/original.size.height)
            let fitted = CGSize(width: original.size.width*scale, height: original.size.height*scale)
            original.draw(in: CGRect(x: (size.width-fitted.width)/2, y: (size.height-fitted.height)/2, width: fitted.width, height: fitted.height))
        }
        return thumbnail
    }
    static func image(_ role: V5ArtworkRole, theme: V5Theme = V5ThemeStore.shared.theme) -> UIImage? {
        guard let url = url(role, theme: theme) else { return nil }
        return V5ArtworkStore.shared.image(at: url, maximumPixelSize: role.displayPixelSize)
    }
    // Isolated V3 candidate import: use the new artwork only when all sixty
    // actual bundle resources are present. Never mix two generations of a theme.
    // The separate CI verifies the exact bytes; frozen V5 artwork remains intact.
    private static func candidateURL(_ role: V5ArtworkRole, theme: V5Theme, bundle: Bundle) -> URL? {
        bundle.url(forResource: role.name(for: theme), withExtension: "png", subdirectory: "V3ThemeArtwork")
    }
    static let usesCompleteCandidateSet: Bool = {
        let bundle = Bundle.main
        return V5Theme.allCases.allSatisfy { theme in
            V5ArtworkRole.allCases.allSatisfy { role in
                candidateURL(role, theme: theme, bundle: bundle) != nil
            }
        }
    }()
    // The independently pinned refinement subset lives beside, not over, the
    // intact sixty-image candidate set. Four texture tiles remain review-only
    // until their seam behavior is approved. All other qualified refinements
    // are evaluated through the actual native and publication renderers.
    static let refinedNames: Set<String> = [
        "v5-celadon-book-cover-art",
        "v5-celadon-emblem",
        "v5-celadon-person-object",
        "v5-celadon-texture",
        "v5-collection-emblem",
        "v5-collection-texture",
        "v5-night-book-cover-art",
        "v5-night-emblem",
        "v5-night-texture",
        "v5-song-emblem",
        "v5-song-flourish",
        "v5-song-texture",
    ]
    private static func refinedURL(_ name: String, bundle: Bundle) -> URL? {
        bundle.url(forResource: name, withExtension: "png", subdirectory: "V3ThemeArtwork/Refined/V3ThemeArtwork")
    }
    static let usesCompleteRefinementSet = refinedNames.allSatisfy { refinedURL($0, bundle: .main) != nil }
    static func isRefinedActive(_ role: V5ArtworkRole, theme: V5Theme) -> Bool {
        usesCompleteCandidateSet && usesCompleteRefinementSet && role != .texture && refinedNames.contains(role.name(for: theme))
    }
    // New-generation remasters are separate from the original 12-item refinement contract.
    // Never select the four rejected legacy texture blobs. Require the complete new set.
    static let remasteredNames: Set<String> = [
        "v5-celadon-flourish",
        "v5-celadon-landscape",
        "v5-celadon-texture",
        "v5-collection-book-cover-art",
        "v5-collection-flourish",
        "v5-collection-landscape",
        "v5-collection-person-object",
        "v5-collection-texture",
        "v5-night-flourish",
        "v5-night-landscape",
        "v5-night-person-object",
        "v5-night-texture",
        "v5-song-book-cover-art",
        "v5-song-landscape",
        "v5-song-person-object",
        "v5-song-texture",
    ]
    private static func remasteredURL(_ name: String, bundle: Bundle) -> URL? {
        bundle.url(forResource: name, withExtension: "png", subdirectory: "V3ThemeArtwork/Remastered/V3ThemeArtwork")
    }
    static let usesCompleteRemasterSet = remasteredNames.allSatisfy { remasteredURL($0, bundle: .main) != nil }
    static func isRemasteredActive(_ role: V5ArtworkRole, theme: V5Theme) -> Bool {
        usesCompleteCandidateSet && usesCompleteRefinementSet && usesCompleteRemasterSet &&
            remasteredNames.contains(role.name(for: theme)) && !isRefinedActive(role, theme: theme)
    }
    static func url(_ role: V5ArtworkRole, theme: V5Theme, bundle: Bundle = .main) -> URL? {
        if bundle.bundleURL == Bundle.main.bundleURL, usesCompleteCandidateSet,
           let candidate = candidateURL(role, theme: theme, bundle: bundle) {
            if isRefinedActive(role, theme: theme),
               let refinement = refinedURL(role.name(for: theme), bundle: bundle) {
                return refinement
            }
            if isRemasteredActive(role, theme: theme),
               let remaster = remasteredURL(role.name(for: theme), bundle: bundle) {
                return remaster
            }
            return candidate
        }
        return bundle.url(forResource: role.name(for: theme), withExtension: "png", subdirectory: "V5Artwork")
            ?? bundle.url(forResource: role.name(for: theme), withExtension: "png")
    }
    static func missing(theme: V5Theme) -> [String] {
        V5ArtworkRole.allCases.filter { url($0, theme: theme) == nil }.map { $0.name(for: theme) + ".png" }
    }
}
/// Screen-only asynchronous artwork. Export renderers use Registry.image synchronously.
struct V5ArtworkLayer<Content: View>: View {
    let role: V5ArtworkRole
    var theme: V5Theme = V5ThemeStore.shared.theme
    @ViewBuilder let content: (UIImage) -> Content
    @State private var loaded: (key: String, image: UIImage)?
    private var key: String { role.name(for: theme) }
    var body: some View {
        ZStack {
            if let loaded, loaded.key == key { content(loaded.image) }
        }
        .task(id: key) {
            guard let url = V5ArtworkRegistry.url(role, theme: theme),
                  let image = await V5ArtworkStore.shared.load(at: url, maximumPixelSize: role.displayPixelSize),
                  !Task.isCancelled else { return }
            loaded = (key, image)
        }
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}
enum V5FeatureKind: String, CaseIterable {
    case bazi, ziwei, palm, face, survey, calendar, qimen, tools
    var artwork: V5ArtworkRole? {
        switch self { case .bazi: return .bazi; case .ziwei: return .ziwei; case .palm: return .palm
        case .face: return .face; case .survey: return .survey; default: return nil }
    }
    var symbol: String {
        switch self { case .bazi: return "circle.lefthalf.filled"; case .ziwei: return "sparkles"; case .palm: return "hand.raised"
        case .face: return "face.smiling"; case .survey: return "mountain.2"; case .calendar: return "calendar"
        case .qimen: return "square.grid.3x3"; case .tools: return "square.grid.2x2" }
    }
}
struct V5FeatureGlyph: View {
    let kind: V5FeatureKind
    var size: CGFloat = 42
    var body: some View {
        Group {
            if let role = kind.artwork, let image = V5ArtworkRegistry.image(role) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                // Functional system symbol while art is missing; never counts as approved original artwork.
                Image(systemName: kind.symbol).font(.system(size: size * 0.76, weight: .ultraLight))
                    .foregroundStyle(V5Palette.color(V5Palette.current.ornamentText))
            }
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}
