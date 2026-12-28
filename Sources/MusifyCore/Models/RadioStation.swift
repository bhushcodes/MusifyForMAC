import Foundation
import GRDB

public struct RadioStation: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "radio_stations"

    public var id: String
    public var name: String
    public var imageUrl: String?
    public var streamUrl: String
    public var genre: String
    public var country: String?
    public var isLiked: Bool
    public var lastPlayedAt: Date?

    public init(
        id: String,
        name: String,
        imageUrl: String? = nil,
        streamUrl: String,
        genre: String,
        country: String? = nil,
        isLiked: Bool = false,
        lastPlayedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.imageUrl = imageUrl
        self.streamUrl = streamUrl
        self.genre = genre
        self.country = country
        self.isLiked = isLiked
        self.lastPlayedAt = lastPlayedAt
    }

    public func toTrack() -> Track {
        Track(
            id: "radio:\(id)",
            title: name,
            artist: genre,
            album: country ?? "Internet Radio",
            artworkUrl: imageUrl,
            localPath: streamUrl,
            sourceType: .radio,
            isLive: true
        )
    }
}
