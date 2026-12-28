import Foundation
import GRDB

public struct LyricLine: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let timestampMs: Int
    public let text: String

    public init(id: UUID = UUID(), timestampMs: Int, text: String) {
        self.id = id
        self.timestampMs = timestampMs
        self.text = text
    }
}

public struct LyricsResult: Codable, Hashable, Sendable {
    public let syncedLines: [LyricLine]
    public let plainText: String
    public let provider: String
    public let isManualEdit: Bool

    public var isSynced: Bool { !syncedLines.isEmpty }

    public init(syncedLines: [LyricLine] = [], plainText: String, provider: String, isManualEdit: Bool = false) {
        self.syncedLines = syncedLines
        self.plainText = plainText
        self.provider = provider
        self.isManualEdit = isManualEdit
    }
}

public struct LyricsCacheRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "lyrics_cache"

    public var cacheKey: String
    public var trackTitle: String
    public var artistName: String
    public var syncedLrc: String?
    public var plainLyrics: String?
    public var provider: String
    public var isManualEdit: Bool
    public var updatedAt: Date

    public init(
        cacheKey: String,
        trackTitle: String,
        artistName: String,
        syncedLrc: String? = nil,
        plainLyrics: String? = nil,
        provider: String,
        isManualEdit: Bool = false,
        updatedAt: Date = Date()
    ) {
        self.cacheKey = cacheKey
        self.trackTitle = trackTitle
        self.artistName = artistName
        self.syncedLrc = syncedLrc
        self.plainLyrics = plainLyrics
        self.provider = provider
        self.isManualEdit = isManualEdit
        self.updatedAt = updatedAt
    }
}
