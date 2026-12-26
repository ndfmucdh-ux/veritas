import SwiftUI
import UIKit

/// Ultra-fast RAM (`NSCache`) + persistent disk (`URLCache`) image loader with in-flight request deduplication.
/// Replaces SwiftUI's uncached `AsyncImage` so PhotoCards never flicker or re-download when scrolling or switching tabs.
@MainActor
final class VeritasImageCache {
    static let shared = VeritasImageCache()

    private let memoryCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 80
        c.totalCostLimit = 48 * 1024 * 1024 // 48 MB RAM
        return c
    }()

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    private init() {}

    func cachedImage(for urlString: String) -> UIImage? {
        memoryCache.object(forKey: urlString as NSString)
    }

    func loadImage(from urlString: String) async -> UIImage? {
        if let hit = memoryCache.object(forKey: urlString as NSString) {
            return hit
        }
        if let existing = inFlight[urlString] {
            return await existing.value
        }

        let task = Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let url = URL(string: urlString) else { return nil }
            var req = URLRequest(url: url)
            req.cachePolicy = .returnCacheDataElseLoad
            do {
                let (data, _) = try await URLSession.shared.data(for: req)
                if let raw = UIImage(data: data) {
                    return raw.preparingForDisplay() ?? raw
                }
            } catch {}
            return nil
        }

        inFlight[urlString] = task
        let result = await task.value
        if let img = result {
            let cost = Int(img.size.width * img.scale * img.size.height * img.scale * 4)
            memoryCache.setObject(img, forKey: urlString as NSString, cost: cost)
        }
        inFlight.removeValue(forKey: urlString)
        return result
    }
}

struct CachedPhotoBackground: View {
    let urlString: String
    var grayscale: Bool = true
    var contrast: Double = 1.06

    @State private var image: UIImage? = nil
    @State private var loadedURL: String = ""

    var body: some View {
        let displayImage: UIImage? = (loadedURL == urlString ? image : nil) ?? VeritasImageCache.shared.cachedImage(for: urlString)
        GeometryReader { geo in
            if let img = displayImage {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .saturation(grayscale ? 0 : 1)
                    .contrast(contrast)
            } else {
                Color(hex: "#141414")
            }
        }
        .task(id: urlString) {
            if let hit = VeritasImageCache.shared.cachedImage(for: urlString) {
                image = hit
                loadedURL = urlString
                return
            }
            if let fetched = await VeritasImageCache.shared.loadImage(from: urlString), !Task.isCancelled {
                image = fetched
                loadedURL = urlString
            }
        }
    }
}
