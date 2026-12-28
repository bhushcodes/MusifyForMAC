import Foundation
import GRDB

public enum PlaylistSourceType: String, Codable, Sendable, CaseIterable {
    case custom
    case youtube
    case album
    case smart
}

public enum PlaylistSortOption: String, Codable, Sendable, CaseIterable {
    case `default` = "default_"
    case title
    case artist
    case dateAdded

    public var displayName: String {
        switch self {
        case .default: return "Default"
        case .title: return "Title"
        case .artist: return "Artist"
        case .dateAdded: return "Date Added"
        }
    }
}

public struct Playlist: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "playlists"

    public var id: String
    public var ytid: String?
    public var title: String
    public var description: String?
    public var artworkUrl: String?
    public var artworkLocalPath: String?
    public var sourceType: PlaylistSourceType
    public var folderId: String?
    public var isLiked: Bool
    public var isPinned: Bool
    public var pinOrder: Int?
    public var externalSyncUrl: String?
    public var lastSyncedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: String = UUID().uuidString,
        ytid: String? = nil,
        title: String,
        description: String? = nil,
        artworkUrl: String? = nil,
        artworkLocalPath: String? = nil,
        sourceType: PlaylistSourceType = .custom,
        folderId: String? = nil,
        isLiked: Bool = false,
        isPinned: Bool = false,
        pinOrder: Int? = nil,
        externalSyncUrl: String? = nil,
        lastSyncedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.ytid = ytid
        self.title = title
        self.description = description
        self.artworkUrl = artworkUrl
        self.artworkLocalPath = artworkLocalPath
        self.sourceType = sourceType
        self.folderId = folderId
        self.isLiked = isLiked
        self.isPinned = isPinned
        self.pinOrder = pinOrder
        self.externalSyncUrl = externalSyncUrl
        self.lastSyncedAt = lastSyncedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct PlaylistTrack: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "playlist_tracks"

    public var playlistId: String
    public var trackId: String
    public var position: Int
    public var addedAt: Date

    public init(playlistId: String, trackId: String, position: Int, addedAt: Date = Date()) {
        self.playlistId = playlistId
        self.trackId = trackId
        self.position = position
        self.addedAt = addedAt
    }
}

public struct PlaylistFolder: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "playlist_folders"

    public var id: String
    public var name: String
    public var createdAt: Date

    public init(id: String = UUID().uuidString, name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}

public struct SmartPlaylistRule: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "smart_playlist_rules"

    public enum Field: String, Codable, Sendable, CaseIterable {
        case title, artist, album, genre, year, sourceType
    }

    public enum Operator: String, Codable, Sendable, CaseIterable {
        case contains, equals, startsWith, greaterThan, lessThan
    }

    public var id: String
    public var playlistId: String
    public var field: Field
    public var op: Operator
    public var value: String

    public init(id: String = UUID().uuidString, playlistId: String, field: Field, op: Operator, value: String) {
        self.id = id
        self.playlistId = playlistId
        self.field = field
        self.op = op
        self.value = value
    }
}
