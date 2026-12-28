import SwiftUI
import AppKit

public actor ImageCache {
    public static let shared = ImageCache()
    private let memoryCache = NSCache<NSString, NSImage>()

    public init() {
        memoryCache.countLimit = 400
    }

    public func image(for urlString: String) async -> NSImage? {
        if let cached = memoryCache.object(forKey: urlString as NSString) {
            return cached
        }
        if urlString.hasPrefix("file://") || urlString.hasPrefix("/") {
            let url = urlString.hasPrefix("file://") ? URL(string: urlString) : URL(fileURLWithPath: urlString)
            if let url, let img = NSImage(contentsOf: url) {
                memoryCache.setObject(img, forKey: urlString as NSString)
                return img
            }
            return nil
        }
        guard let url = URL(string: urlString) else { return nil }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let img = NSImage(data: data) else {
                return nil
            }
            memoryCache.setObject(img, forKey: urlString as NSString)
            return img
        } catch {
            return nil
        }
    }
}

public struct NeoArtworkView: View {
    let urlString: String?
    let fallbackIcon: String
    let accentColor: Color
    let size: CGFloat

    @State private var loadedImage: NSImage?

    public init(
        urlString: String?,
        fallbackIcon: String = "music.note",
        accentColor: Color = NeoColor.skyBlue,
        size: CGFloat = 56
    ) {
        self.urlString = urlString
        self.fallbackIcon = fallbackIcon
        self.accentColor = accentColor
        self.size = size
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: max(8, size * 0.14), style: .continuous)
        ZStack {
            accentColor.opacity(0.25)
                .background(.ultraThinMaterial)
            if let loadedImage {
                Image(nsImage: loadedImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: fallbackIcon)
                    .font(.system(size: max(14, size * 0.36), weight: .semibold))
                    .foregroundStyle(.primary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay(shape.stroke(Color.white.opacity(0.3), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.18), radius: 6, x: 0, y: 3)
        .task(id: urlString) {
            loadedImage = nil
            guard let urlString, !urlString.isEmpty else { return }
            loadedImage = await ImageCache.shared.image(for: urlString)
        }
    }
}
