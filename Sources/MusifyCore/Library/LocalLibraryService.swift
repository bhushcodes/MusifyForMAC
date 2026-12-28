import Foundation
import AVFoundation
import GRDB

@MainActor
public final class LocalLibraryService: ObservableObject {
    public static let supportedExtensions: Set<String> = ["mp3", "flac", "wav", "aac", "m4a", "alac", "aiff", "aif"]

    @Published public private(set) var localTracks: [Track] = []
    @Published public private(set) var monitoredFolders: [MonitoredFolder] = []
    @Published public private(set) var isScanning: Bool = false

    private let db: DatabaseQueue
    private let trackRepo: TrackRepository

    public init(db: DatabaseQueue, trackRepo: TrackRepository) {
        self.db = db
        self.trackRepo = trackRepo
    }

    public func loadLocalLibrary() async {
        do {
            localTracks = try await trackRepo.fetchAllLocal()
            monitoredFolders = try await db.read { db in
                try MonitoredFolder.order(Column("path").asc).fetchAll(db)
            }
        } catch {
            await AppLogger.shared.log("Failed to load local library: \(error)", level: .error, category: "Library")
        }
    }

    public func importFiles(_ urls: [URL]) async -> Int {
        isScanning = true
        defer { isScanning = false }

        var importedCount = 0
        for url in urls {
            let ext = url.pathExtension.lowercased()
            guard Self.supportedExtensions.contains(ext) else { continue }
            if let track = await extractMetadata(from: url) {
                do {
                    try await trackRepo.upsert(track)
                    importedCount += 1
                } catch {
                    await AppLogger.shared.log("Failed to save local track \(url.lastPathComponent): \(error)", level: .error, category: "Library")
                }
            }
        }
        await loadLocalLibrary()
        return importedCount
    }

    public func addMonitoredFolder(_ folderURL: URL) async {
        do {
            let bookmark = try folderURL.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            let folder = MonitoredFolder(path: folderURL.path, bookmarkData: bookmark)
            try await db.write { db in
                try folder.save(db)
            }
            await scanFolder(folderURL)
            await loadLocalLibrary()
        } catch {
            await AppLogger.shared.log("Failed to bookmark folder \(folderURL.path): \(error)", level: .error, category: "Library")
        }
    }

    public func removeMonitoredFolder(_ folder: MonitoredFolder) async {
        _ = try? await db.write { db in
            try MonitoredFolder.deleteOne(db, key: folder.id)
        }
        await loadLocalLibrary()
    }

    public func rescanMonitoredFolders() async {
        isScanning = true
        defer { isScanning = false }
        for folder in monitoredFolders where folder.isAutoScanEnabled {
            var isStale = false
            if let url = try? URL(resolvingBookmarkData: folder.bookmarkData, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &isStale) {
                let accessed = url.startAccessingSecurityScopedResource()
                await scanFolder(url)
                if accessed { url.stopAccessingSecurityScopedResource() }
            } else {
                await scanFolder(URL(fileURLWithPath: folder.path))
            }
        }
        await loadLocalLibrary()
    }

    public func removeLocalTrack(_ track: Track) async {
        try? await trackRepo.delete(id: track.id)
        await loadLocalLibrary()
    }

    private func scanFolder(_ folderURL: URL) async {
        guard let enumerator = FileManager.default.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        var audioURLs: [URL] = []
        while let fileURL = enumerator.nextObject() as? URL {
            if Self.supportedExtensions.contains(fileURL.pathExtension.lowercased()) {
                audioURLs.append(fileURL)
            }
        }
        for url in audioURLs {
            if let track = await extractMetadata(from: url) {
                try? await trackRepo.upsert(track)
            }
        }
    }

    public func extractMetadata(from url: URL) async -> Track? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        let asset = AVURLAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Unknown Artist"
        var album: String?
        var albumArtist: String?
        var genre: String?
        var year: Int?
        var trackNumber: Int?
        var artworkLocalPath: String?

        do {
            let duration = try await asset.load(.duration)
            let durationMs = duration.seconds.isFinite && duration.seconds > 0 ? Int(duration.seconds * 1000) : nil
            let metadata = try await asset.load(.commonMetadata)

            for item in metadata {
                guard let key = item.commonKey else { continue }
                switch key {
                case .commonKeyTitle:
                    if let val = try? await item.load(.stringValue), !val.isEmpty { title = val }
                case .commonKeyArtist:
                    if let val = try? await item.load(.stringValue), !val.isEmpty { artist = val }
                case .commonKeyAlbumName:
                    if let val = try? await item.load(.stringValue), !val.isEmpty { album = val }
                case .commonKeyType:
                    if let val = try? await item.load(.stringValue), !val.isEmpty { genre = val }
                case .commonKeyArtwork:
                    if let data = try? await item.load(.dataValue) {
                        artworkLocalPath = saveCachedArtwork(data: data, fileKey: url.path)
                    }
                default:
                    break
                }
            }

            let allMeta = try await asset.load(.metadata)
            for item in allMeta {
                let idStr = item.identifier?.rawValue.lowercased() ?? ""
                if idStr.contains("albumartist"), let val = try? await item.load(.stringValue) {
                    albumArtist = val
                } else if idStr.contains("tracknumber"), let num = try? await item.load(.numberValue) {
                    trackNumber = num.intValue
                } else if idStr.contains("year") || idStr.contains("date"), let val = try? await item.load(.stringValue), let y = Int(val.prefix(4)) {
                    year = y
                }
            }

            let bookmark = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            let trackId = "local:\(url.path)"
            return Track(
                id: trackId,
                title: title,
                artist: artist,
                album: album,
                albumArtist: albumArtist,
                durationMs: durationMs,
                artworkUrl: artworkLocalPath,
                localPath: url.path,
                bookmarkData: bookmark,
                sourceType: .local,
                format: url.pathExtension.uppercased(),
                year: year,
                genre: genre,
                trackNumber: trackNumber
            )
        } catch {
            return nil
        }
    }

    private func saveCachedArtwork(data: Data, fileKey: String) -> String? {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let artDir = appSupport.appendingPathComponent("Musify/ArtworkCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: artDir, withIntermediateDirectories: true)
        let hash = String(fileKey.hashValue)
        let fileURL = artDir.appendingPathComponent("\(hash).jpg")
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try? data.write(to: fileURL)
        }
        return fileURL.path
    }
}
