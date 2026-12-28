import Foundation
import GRDB

public struct MonitoredFolder: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "monitored_folders"

    public var id: String
    public var path: String
    public var bookmarkData: Data
    public var isAutoScanEnabled: Bool
    public var lastScannedAt: Date?

    public init(id: String = UUID().uuidString, path: String, bookmarkData: Data, isAutoScanEnabled: Bool = true, lastScannedAt: Date? = nil) {
        self.id = id
        self.path = path
        self.bookmarkData = bookmarkData
        self.isAutoScanEnabled = isAutoScanEnabled
        self.lastScannedAt = lastScannedAt
    }
}

public struct FavoriteRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "favorites"

    public var trackId: String
    public var addedAt: Date

    public init(trackId: String, addedAt: Date = Date()) {
        self.trackId = trackId
        self.addedAt = addedAt
    }
}

public struct SponsorSegment: Codable, Hashable, Sendable {
    public let category: String
    public let startTime: TimeInterval
    public let endTime: TimeInterval

    public init(category: String, startTime: TimeInterval, endTime: TimeInterval) {
        self.category = category
        self.startTime = startTime
        self.endTime = endTime
    }
}
