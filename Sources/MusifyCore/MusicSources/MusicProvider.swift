import Foundation
import GRDB

public struct ProviderCapability: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let searchTracks = ProviderCapability(rawValue: 1 << 0)
    public static let searchAlbums = ProviderCapability(rawValue: 1 << 1)
    public static let searchArtists = ProviderCapability(rawValue: 1 << 2)
    public static let searchPlaylists = ProviderCapability(rawValue: 1 << 3)
    public static let resolveStream = ProviderCapability(rawValue: 1 << 4)
    public static let fetchMetadata = ProviderCapability(rawValue: 1 << 5)
    public static let fetchRecommendations = ProviderCapability(rawValue: 1 << 6)
    public static let fetchArtistProfile = ProviderCapability(rawValue: 1 << 7)
    public static let fetchPlaylist = ProviderCapability(rawValue: 1 << 8)
}

public struct ResolvedStream: Sendable {
    public let url: URL
    public let headers: [String: String]
    public let bitrate: Int?
    public let mimeType: String?
    public let expiresAt: Date?

    public init(url: URL, headers: [String: String] = [:], bitrate: Int? = nil, mimeType: String? = nil, expiresAt: Date? = nil) {
        self.url = url
        self.headers = headers
        self.bitrate = bitrate
        self.mimeType = mimeType
        self.expiresAt = expiresAt
    }
}

public struct SearchResultsBundle: Sendable {
    public var tracks: [Track] = []
    public var albums: [Album] = []
    public var artists: [Artist] = []
    public var playlists: [Playlist] = []

    public init(tracks: [Track] = [], albums: [Album] = [], artists: [Artist] = [], playlists: [Playlist] = []) {
        self.tracks = tracks
        self.albums = albums
        self.artists = artists
        self.playlists = playlists
    }
}

public protocol MusicProvider: Sendable {
    var id: String { get }
    var name: String { get }
    var capabilities: ProviderCapability { get }

    func search(query: String) async throws -> SearchResultsBundle
    func suggestions(query: String) async throws -> [String]
    func resolveStream(for track: Track, quality: AudioQuality) async throws -> ResolvedStream
    func fetchPlaylistTracks(playlistId: String) async throws -> (playlist: Playlist?, tracks: [Track])
    func fetchArtistProfile(channelId: String) async throws -> ArtistProfile
    func fetchRelatedTracks(videoId: String) async throws -> [Track]
}

public enum ProviderError: LocalizedError, Sendable {
    case unsupportedOperation
    case streamUnavailable(String)
    case networkError(String)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .unsupportedOperation: return "This provider does not support the requested operation."
        case .streamUnavailable(let msg): return "Stream unavailable: \(msg)"
        case .networkError(let msg): return "Network error: \(msg)"
        case .invalidResponse: return "Invalid response from provider."
        }
    }
}

@MainActor
public final class ProviderManager: ObservableObject {
    @Published public private(set) var providerRecords: [MusicProviderRecord] = []
    private var providers: [String: any MusicProvider] = [:]
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func register(_ provider: any MusicProvider) {
        providers[provider.id] = provider
    }

    public func loadProviderStates() async {
        do {
            providerRecords = try await db.read { db in
                try MusicProviderRecord.fetchAll(db)
            }
        } catch {
            await AppLogger.shared.log("Failed to load provider states: \(error)", level: .error, category: "Providers")
        }
    }

    public func setProviderEnabled(id: String, enabled: Bool) async {
        do {
            try await db.write { db in
                try db.execute(
                    sql: "UPDATE music_providers SET isEnabled = ?, updatedAt = ? WHERE id = ?",
                    arguments: [enabled, Date(), id]
                )
            }
            await loadProviderStates()
        } catch {
            await AppLogger.shared.log("Failed to update provider state: \(error)", level: .error, category: "Providers")
        }
    }

    public func isEnabled(_ id: String) -> Bool {
        providerRecords.first(where: { $0.id == id })?.isEnabled ?? true
    }

    public func provider(for id: String) -> (any MusicProvider)? {
        providers[id]
    }

    public func allProviders() -> [any MusicProvider] {
        Array(providers.values)
    }

    public func searchAll(query: String) async -> SearchResultsBundle {
        var combined = SearchResultsBundle()
        let active = providers.values.filter { isEnabled($0.id) }
        await withTaskGroup(of: SearchResultsBundle?.self) { group in
            for provider in active {
                group.addTask {
                    try? await provider.search(query: query)
                }
            }
            for await result in group {
                if let result {
                    for t in result.tracks where !combined.tracks.contains(where: { $0.id == t.id }) {
                        combined.tracks.append(t)
                    }
                    for a in result.albums where !combined.albums.contains(where: { $0.id == a.id }) {
                        combined.albums.append(a)
                    }
                    for ar in result.artists where !combined.artists.contains(where: { $0.id == ar.id }) {
                        combined.artists.append(ar)
                    }
                    for p in result.playlists where !combined.playlists.contains(where: { $0.id == p.id }) {
                        combined.playlists.append(p)
                    }
                }
            }
        }
        return combined
    }
}
