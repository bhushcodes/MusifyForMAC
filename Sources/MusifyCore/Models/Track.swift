import Foundation
import GRDB

public enum TrackSourceType: String, Codable, Sendable, CaseIterable {
    case youtube
    case youtubeMusic
    case local
    case radio
}

public struct Track: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "tracks"

    public var id: String
    public var ytid: String?
    public var title: String
    public var artist: String
    public var album: String?
    public var albumArtist: String?
    public var durationMs: Int?
    public var artworkUrl: String?
    public var localPath: String?
    public var bookmarkData: Data?
    public var sourceType: TrackSourceType
    public var format: String?
    public var bitrate: Int?
    public var year: Int?
    public var genre: String?
    public var trackNumber: Int?
    public var isLive: Bool
    public var dateAdded: Date

    public init(
        id: String = UUID().uuidString,
        ytid: String? = nil,
        title: String,
        artist: String,
        album: String? = nil,
        albumArtist: String? = nil,
        durationMs: Int? = nil,
        artworkUrl: String? = nil,
        localPath: String? = nil,
        bookmarkData: Data? = nil,
        sourceType: TrackSourceType = .youtube,
        format: String? = nil,
        bitrate: Int? = nil,
        year: Int? = nil,
        genre: String? = nil,
        trackNumber: Int? = nil,
        isLive: Bool = false,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.ytid = ytid
        self.title = title
        self.artist = artist
        self.album = album
        self.albumArtist = albumArtist
        self.durationMs = durationMs
        self.artworkUrl = artworkUrl
        self.localPath = localPath
        self.bookmarkData = bookmarkData
        self.sourceType = sourceType
        self.format = format
        self.bitrate = bitrate
        self.year = year
        self.genre = genre
        self.trackNumber = trackNumber
        self.isLive = isLive
        self.dateAdded = dateAdded
    }

    public var durationSeconds: TimeInterval {
        TimeInterval(durationMs ?? 0) / 1000.0
    }

    public var isLocal: Bool {
        sourceType == .local || id.hasPrefix("local:")
    }
}

public struct QueueItem: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "playback_queue"

    public var id: String { "\(position)_\(trackId)" }
    public var position: Int
    public var trackId: String
    public var isCurrent: Bool

    public init(position: Int, trackId: String, isCurrent: Bool = false) {
        self.position = position
        self.trackId = trackId
        self.isCurrent = isCurrent
    }
}
