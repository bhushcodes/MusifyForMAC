import Foundation
import GRDB

@MainActor
public final class DownloadManager: ObservableObject {
    @Published public private(set) var downloads: [DownloadRecord] = []
    @Published public private(set) var tracksById: [String: Track] = [:]
    @Published public private(set) var totalStorageBytes: Int64 = 0

    private let db: DatabaseQueue
    private let providerManager: ProviderManager
    private let sponsorBlock: SponsorBlockService
    private var activeTasks: [String: Task<Void, Never>] = [:]
    public var downloadDirectory: URL

    public init(db: DatabaseQueue, providerManager: ProviderManager, sponsorBlock: SponsorBlockService) {
        self.db = db
        self.providerManager = providerManager
        self.sponsorBlock = sponsorBlock
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.downloadDirectory = appSupport.appendingPathComponent("Musify/Downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: downloadDirectory, withIntermediateDirectories: true)
    }

    public func loadDownloads() async {
        do {
            let records = try await db.read { db in
                try DownloadRecord.order(Column("downloadedAt").desc).fetchAll(db)
            }
            let trackIds = records.map(\.trackId)
            let tracks = try await db.read { db in
                try Track.filter(trackIds.contains(Column("id"))).fetchAll(db)
            }
            self.downloads = records
            self.tracksById = Dictionary(uniqueKeysWithValues: tracks.map { ($0.id, $0) })
            self.totalStorageBytes = records.filter { $0.status == .completed }.reduce(0) { $0 + $1.fileSizeBytes }
        } catch {
            await AppLogger.shared.log("Failed to load downloads: \(error)", level: .error, category: "Downloads")
        }
    }

    public func localFileURL(for trackId: String) -> URL? {
        guard let record = downloads.first(where: { $0.trackId == trackId && $0.status == .completed }) else {
            return nil
        }
        let url = URL(fileURLWithPath: record.localFilePath)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    public func downloadTrack(_ track: Track, quality: AudioQuality = .high) {
        guard track.sourceType == .youtube || track.sourceType == .youtubeMusic else { return }
        if activeTasks[track.id] != nil { return }

        let safeName = track.id.replacingOccurrences(of: ":", with: "_")
        let destURL = downloadDirectory.appendingPathComponent("\(safeName).m4a")

        var record = DownloadRecord(
            trackId: track.id,
            localFilePath: destURL.path,
            status: .downloading,
            progress: 0.05
        )
        upsertRecord(record, track: track)

        activeTasks[track.id] = Task { [weak self] in
            guard let self else { return }
            defer { self.activeTasks.removeValue(forKey: track.id) }

            do {
                guard let ytProvider = self.providerManager.provider(for: "youtube") else {
                    throw ProviderError.unsupportedOperation
                }
                let resolved = try await ytProvider.resolveStream(for: track, quality: quality)
                var request = URLRequest(url: resolved.url)
                for (k, v) in resolved.headers {
                    request.setValue(v, forHTTPHeaderField: k)
                }

                let session = await ProxyService.shared.makeURLSession(timeout: 60)
                let (tempURL, response) = try await session.download(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw ProviderError.networkError("Download failed with HTTP status")
                }

                if FileManager.default.fileExists(atPath: destURL.path) {
                    try FileManager.default.removeItem(at: destURL)
                }
                try FileManager.default.moveItem(at: tempURL, to: destURL)

                let attrs = try FileManager.default.attributesOfItem(atPath: destURL.path)
                let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0

                var sponsorJson: String?
                if let ytid = track.ytid {
                    let segments = await self.sponsorBlock.fetchSkipSegments(videoID: ytid)
                    if !segments.isEmpty, let data = try? JSONEncoder().encode(segments) {
                        sponsorJson = String(data: data, encoding: .utf8)
                    }
                }

                record.status = .completed
                record.progress = 1.0
                record.fileSizeBytes = size
                record.sponsorSegmentsJson = sponsorJson
                record.downloadedAt = Date()
                self.upsertRecord(record, track: track)
            } catch is CancellationError {
                record.status = .cancelled
                self.upsertRecord(record, track: track)
            } catch {
                record.status = .failed
                record.errorMessage = error.localizedDescription
                self.upsertRecord(record, track: track)
            }
        }
    }

    public func cancelDownload(trackId: String) {
        activeTasks[trackId]?.cancel()
        activeTasks.removeValue(forKey: trackId)
        if var existing = downloads.first(where: { $0.trackId == trackId }) {
            existing.status = .cancelled
            upsertRecord(existing, track: tracksById[trackId])
        }
    }

    public func retryDownload(trackId: String, quality: AudioQuality = .high) {
        guard let track = tracksById[trackId] else { return }
        downloadTrack(track, quality: quality)
    }

    public func deleteDownload(trackId: String) async {
        activeTasks[trackId]?.cancel()
        activeTasks.removeValue(forKey: trackId)
        if let existing = downloads.first(where: { $0.trackId == trackId }) {
            try? FileManager.default.removeItem(atPath: existing.localFilePath)
        }
        _ = try? await db.write { db in
            try DownloadRecord.deleteOne(db, key: trackId)
        }
        await loadDownloads()
    }

    public func clearAllDownloads() async {
        for task in activeTasks.values { task.cancel() }
        activeTasks.removeAll()
        for record in downloads {
            try? FileManager.default.removeItem(atPath: record.localFilePath)
        }
        try? await db.write { db in
            try db.execute(sql: "DELETE FROM downloads")
        }
        await loadDownloads()
    }

    private func upsertRecord(_ record: DownloadRecord, track: Track?) {
        Task {
            try? await db.write { db in
                if let track { try track.save(db) }
                try record.save(db)
            }
            await loadDownloads()
        }
    }
}
