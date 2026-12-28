import Foundation
import GRDB

public actor TrackRepository {
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func upsert(_ track: Track) throws {
        try db.write { db in
            try track.save(db)
        }
    }

    public func upsert(_ tracks: [Track]) throws {
        try db.write { db in
            for track in tracks {
                try track.save(db)
            }
        }
    }

    public func fetch(id: String) throws -> Track? {
        try db.read { db in
            try Track.fetchOne(db, key: id)
        }
    }

    public func fetchAllLocal() throws -> [Track] {
        try db.read { db in
            try Track
                .filter(Column("sourceType") == TrackSourceType.local.rawValue)
                .order(Column("dateAdded").desc)
                .fetchAll(db)
        }
    }

    public func delete(id: String) throws {
        try db.write { db in
            _ = try Track.deleteOne(db, key: id)
        }
    }

    public func isFavorite(trackId: String) throws -> Bool {
        try db.read { db in
            try FavoriteRecord.fetchOne(db, key: trackId) != nil
        }
    }

    public func setFavorite(track: Track, isFavorite: Bool) throws {
        try db.write { db in
            try track.save(db)
            if isFavorite {
                try FavoriteRecord(trackId: track.id).save(db)
            } else {
                _ = try FavoriteRecord.deleteOne(db, key: track.id)
            }
        }
    }

    public func fetchFavorites() throws -> [Track] {
        try db.read { db in
            let sql = """
            SELECT tracks.* FROM tracks
            INNER JOIN favorites ON favorites.trackId = tracks.id
            ORDER BY favorites.addedAt DESC
            """
            return try Track.fetchAll(db, sql: sql)
        }
    }

    public func fetchRecentlyPlayed(limit: Int = 100) throws -> [Track] {
        try db.read { db in
            let sql = """
            SELECT tracks.* FROM tracks
            INNER JOIN (
                SELECT trackId, MAX(playedAt) AS lastPlayed
                FROM listening_history
                GROUP BY trackId
            ) h ON h.trackId = tracks.id
            ORDER BY h.lastPlayed DESC
            LIMIT ?
            """
            return try Track.fetchAll(db, sql: sql, arguments: [limit])
        }
    }

    public func fetchMostPlayed(limit: Int = 50) throws -> [TrackPlaySummary] {
        try db.read { db in
            let sql = """
            SELECT tracks.*, COUNT(h.id) AS playCount, COALESCE(SUM(h.durationListenedMs), 0) AS totalMs
            FROM tracks
            INNER JOIN listening_history h ON h.trackId = tracks.id
            WHERE h.qualifiedPlay = 1
            GROUP BY tracks.id
            ORDER BY playCount DESC, totalMs DESC
            LIMIT ?
            """
            let rows = try Row.fetchAll(db, sql: sql, arguments: [limit])
            return try rows.map { row in
                let track = try Track(row: row)
                let count: Int = row["playCount"]
                let totalMs: Int = row["totalMs"]
                return TrackPlaySummary(track: track, playCount: count, totalListenedSeconds: totalMs / 1000)
            }
        }
    }

    public func saveQueue(_ tracks: [Track], currentIndex: Int?) throws {
        try db.write { db in
            try db.execute(sql: "DELETE FROM playback_queue")
            for (index, track) in tracks.enumerated() {
                try track.save(db)
                let item = QueueItem(position: index, trackId: track.id, isCurrent: index == currentIndex)
                try item.insert(db)
            }
        }
    }

    public func loadQueue() throws -> (tracks: [Track], currentIndex: Int?) {
        try db.read { db in
            let items = try QueueItem.order(Column("position").asc).fetchAll(db)
            var tracks: [Track] = []
            var currentIndex: Int?
            for (idx, item) in items.enumerated() {
                if let track = try Track.fetchOne(db, key: item.trackId) {
                    tracks.append(track)
                    if item.isCurrent {
                        currentIndex = idx
                    }
                }
            }
            return (tracks, currentIndex)
        }
    }
}
