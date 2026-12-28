import Foundation
import GRDB

public struct Artist: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "artists"

    public var id: String
    public var channelId: String
    public var name: String
    public var artworkUrl: String?
    public var description: String?
    public var monthlyListeners: String?
    public var isLiked: Bool

    public init(
        id: String = UUID().uuidString,
        channelId: String,
        name: String,
        artworkUrl: String? = nil,
        description: String? = nil,
        monthlyListeners: String? = nil,
        isLiked: Bool = false
    ) {
        self.id = id
        self.channelId = channelId
        self.name = name
        self.artworkUrl = artworkUrl
        self.description = description
        self.monthlyListeners = monthlyListeners
        self.isLiked = isLiked
    }
}

public struct Album: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "albums"

    public var id: String
    public var browseId: String
    public var title: String
    public var artist: String
    public var artworkUrl: String?
    public var year: String?
    public var isSingleOrEP: Bool
    public var isLiked: Bool

    public init(
        id: String = UUID().uuidString,
        browseId: String,
        title: String,
        artist: String,
        artworkUrl: String? = nil,
        year: String? = nil,
        isSingleOrEP: Bool = false,
        isLiked: Bool = false
    ) {
        self.id = id
        self.browseId = browseId
        self.title = title
        self.artist = artist
        self.artworkUrl = artworkUrl
        self.year = year
        self.isSingleOrEP = isSingleOrEP
        self.isLiked = isLiked
    }
}

public struct ArtistProfile: Sendable {
    public let artist: Artist
    public let topSongs: [Track]
    public let albums: [Album]
    public let singlesAndEPs: [Album]
    public let relatedArtists: [Artist]

    public init(artist: Artist, topSongs: [Track], albums: [Album], singlesAndEPs: [Album], relatedArtists: [Artist]) {
        self.artist = artist
        self.topSongs = topSongs
        self.albums = albums
        self.singlesAndEPs = singlesAndEPs
        self.relatedArtists = relatedArtists
    }
}
