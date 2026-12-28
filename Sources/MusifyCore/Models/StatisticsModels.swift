import Foundation
import GRDB

public struct ListeningHistoryRecord: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "listening_history"

    public var id: String
    public var trackId: String
    public var playedAt: Date
    public var durationListenedMs: Int
    public var qualifiedPlay: Bool

    public init(
        id: String = UUID().uuidString,
        trackId: String,
        playedAt: Date = Date(),
        durationListenedMs: Int,
        qualifiedPlay: Bool
    ) {
        self.id = id
        self.trackId = trackId
        self.playedAt = playedAt
        self.durationListenedMs = durationListenedMs
        self.qualifiedPlay = qualifiedPlay
    }
}

public struct TrackPlaySummary: Identifiable, Sendable {
    public var id: String { track.id }
    public let track: Track
    public let playCount: Int
    public let totalListenedSeconds: Int
}

public struct ArtistPlaySummary: Identifiable, Sendable {
    public var id: String { artist }
    public let artist: String
    public let playCount: Int
    public let totalListenedSeconds: Int
}

public struct GenreStat: Identifiable, Sendable {
    public var id: String { genre }
    public let genre: String
    public let count: Int
}

public struct MonthlyRecap: Identifiable, Sendable {
    public var id: String { monthKey }
    public let monthKey: String
    public let displayTitle: String
    public let totalMinutes: Int
    public let topTracks: [TrackPlaySummary]
}

public struct WrappedSummary: Sendable {
    public enum RepeatLevel: String, Sendable {
        case takeover = "Takeover"
        case clearFavorite = "Clear Favorite"
        case neckAndNeck = "Neck and Neck"
        case soloFavorite = "Solo Favorite"
    }

    public let year: Int
    public let totalMinutes: Int
    public let totalTracksPlayed: Int
    public let topSongs: [TrackPlaySummary]
    public let topArtists: [ArtistPlaySummary]
    public let topMonth: MonthlyRecap?
    public let repeatLevel: RepeatLevel
}
