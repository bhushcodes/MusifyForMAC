import Foundation
import GRDB

public enum SyncCategory: String, Codable, Sendable, CaseIterable {
    case favourites
    case playlists
    case recent
    case recap
    case searches
    case radio

    public var displayName: String {
        switch self {
        case .favourites: return "Favorites"
        case .playlists: return "Playlists"
        case .recent: return "Recently Played"
        case .recap: return "Listening Recap"
        case .searches: return "Search History"
        case .radio: return "Liked Radio Stations"
        }
    }
}

public struct LocalSyncPeer: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "local_sync_peers"

    public var id: String { deviceId }
    public var deviceId: String
    public var name: String
    public var sharedSecretHex: String
    public var lastSeenAt: Date?
    public var lastSyncedAt: Date?

    public init(deviceId: String, name: String, sharedSecretHex: String, lastSeenAt: Date? = nil, lastSyncedAt: Date? = nil) {
        self.deviceId = deviceId
        self.name = name
        self.sharedSecretHex = sharedSecretHex
        self.lastSeenAt = lastSeenAt
        self.lastSyncedAt = lastSyncedAt
    }
}

public struct DiscoveredSyncDevice: Identifiable, Hashable, Sendable {
    public var id: String { deviceId }
    public let deviceId: String
    public let name: String
    public let host: String
    public let port: UInt16
    public let discoveredAt: Date

    public init(deviceId: String, name: String, host: String, port: UInt16, discoveredAt: Date = Date()) {
        self.deviceId = deviceId
        self.name = name
        self.host = host
        self.port = port
        self.discoveredAt = discoveredAt
    }
}

public struct SyncCell: Codable, Hashable, Sendable {
    public var valueJson: String
    public var clock: Int64
    public var device: String
    public var deleted: Bool

    public init(valueJson: String, clock: Int64, device: String, deleted: Bool = false) {
        self.valueJson = valueJson
        self.clock = clock
        self.device = device
        self.deleted = deleted
    }
}

public struct SyncDocument: Codable, Sendable {
    public var schemaVersion: Int
    public var cells: [String: SyncCell]

    public init(schemaVersion: Int = 3, cells: [String: SyncCell] = [:]) {
        self.schemaVersion = schemaVersion
        self.cells = cells
    }
}
