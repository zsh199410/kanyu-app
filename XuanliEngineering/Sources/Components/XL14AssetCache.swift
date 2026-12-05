import SwiftUI
import UIKit
import ImageIO

// Only a caller-provided approved allowlist is accepted. Decode downsampled, not full atlases.
public struct XL14AssetSpec: Sendable {
    public let url: URL; public let maxPixels: Int
    public init(url: URL, maxPixels: Int) { self.url = url; self.maxPixels = maxPixels }
}
@MainActor public final class XL14AssetCache {
    private let entries: [String: XL14AssetSpec]
    private let cache = NSCache<NSString, UIImage>()
    private let center: NotificationCenter
    private var observer: NSObjectProtocol?
    public init(entries: [String: XL14AssetSpec], budgetBytes: Int = 48 * 1024 * 1024, center: NotificationCenter = .default) {
        self.entries = entries; self.center = center
        cache.totalCostLimit = max(1, budgetBytes); cache.countLimit = 96
        observer = center.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.clear() } }
    }
    deinit { if let observer { center.removeObserver(observer) } }
    public func clear() { cache.removeAllObjects() }
    public func image(id: String, pixels: Int) async -> UIImage? {
        guard let item = entries[id], item.url.isFileURL, pixels > 0, item.maxPixels > 0 else { return nil }
        let size = min(min(pixels, item.maxPixels), 4096), key = "\(id):\(size)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let url = item.url
        // CGImage is immutable; the worker does not touch SwiftUI or UIKit state.
        let decoded = await Task.detached(priority: .userInitiated) { () -> CGImage? in
            guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: size, kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        }.value
        guard !Task.isCancelled, let decoded else { return nil }
        let image = UIImage(cgImage: decoded); cache.setObject(image, forKey: key, cost: decoded.bytesPerRow * decoded.height); return image
    }
}
public struct XL14CachedArt: View {
    let cache: XL14AssetCache; let id: String; let pixels: Int
    @State private var image: UIImage?
    @State private var loadedKey: String?
    public init(cache: XL14AssetCache, id: String, pixels: Int) { self.cache = cache; self.id = id; self.pixels = pixels }
    public var body: some View {
        let key = "\(id):\(pixels)"
        Group { if loadedKey == key, let image { Image(uiImage: image).resizable().scaledToFit() } else { Color.clear } }
            .task(id: key) { image = nil; loadedKey = nil; let result = await cache.image(id: id, pixels: pixels); if !Task.isCancelled { image = result; loadedKey = key } }
            .accessibilityHidden(true)
    }
}
