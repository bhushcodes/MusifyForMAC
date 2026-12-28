import Foundation
import GRDB

public enum AppThemeMode: String, Codable, Sendable, CaseIterable {
    case system
    case light
    case dark
}

public enum AudioQuality: String, Codable, Sendable, CaseIterable {
    case low
    case medium
    case high
}

public enum RepeatMode: Int, Codable, Sendable, CaseIterable {
    case none = 0
    case all = 1
    case one = 2
}

public enum DownloadStatus: String, Codable, Sendable {
    case queued
    case downloading
    case paused
    case completed
    case failed
    case cancelled
}

public struct DownloadRecord: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "downloads"

    public var id: String { trackId }
    public var trackId: String
    public var localFilePath: String
    public var artworkLocalPath: String?
    public var sponsorSegmentsJson: String?
    public var status: DownloadStatus
    public var progress: Double
    public var fileSizeBytes: Int64
    public var errorMessage: String?
    public var downloadedAt: Date

    public init(
        trackId: String,
        localFilePath: String,
        artworkLocalPath: String? = nil,
        sponsorSegmentsJson: String? = nil,
        status: DownloadStatus = .queued,
        progress: Double = 0,
        fileSizeBytes: Int64 = 0,
        errorMessage: String? = nil,
        downloadedAt: Date = Date()
    ) {
        self.trackId = trackId
        self.localFilePath = localFilePath
        self.artworkLocalPath = artworkLocalPath
        self.sponsorSegmentsJson = sponsorSegmentsJson
        self.status = status
        self.progress = progress
        self.fileSizeBytes = fileSizeBytes
        self.errorMessage = errorMessage
        self.downloadedAt = downloadedAt
    }
}

public struct UserSettingRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "user_settings"

    public var key: String
    public var valueJson: String

    public init(key: String, valueJson: String) {
        self.key = key
        self.valueJson = valueJson
    }
}

public struct SearchHistoryRecord: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "search_history"

    public var id: String { query }
    public var query: String
    public var searchedAt: Date

    public init(query: String, searchedAt: Date = Date()) {
        self.query = query
        self.searchedAt = searchedAt
    }
}

public struct MusicProviderRecord: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "music_providers"

    public var id: String
    public var name: String
    public var isEnabled: Bool
    public var configJson: String
    public var updatedAt: Date

    public init(id: String, name: String, isEnabled: Bool = true, configJson: String = "{}", updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.configJson = configJson
        self.updatedAt = updatedAt
    }
}
