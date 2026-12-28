import Foundation
import GRDB

public actor RadioRepository {
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func seedStationsIfNeeded(_ stations: [RadioStation]) throws {
        try db.write { db in
            let count = try RadioStation.fetchCount(db)
            if count == 0 {
                for station in stations {
                    try station.insert(db)
                }
            }
        }
    }

    public func fetchAll() throws -> [RadioStation] {
        try db.read { db in
            try RadioStation
                .order(Column("isLiked").desc, Column("name").asc)
                .fetchAll(db)
        }
    }

    public func toggleLike(stationId: String) throws -> Bool {
        try db.write { db in
            guard var station = try RadioStation.fetchOne(db, key: stationId) else {
                return false
            }
            station.isLiked.toggle()
            try station.update(db)
            return station.isLiked
        }
    }

    public func markPlayed(stationId: String) throws {
        try db.write { db in
            try db.execute(
                sql: "UPDATE radio_stations SET lastPlayedAt = ? WHERE id = ?",
                arguments: [Date(), stationId]
            )
        }
    }

    public func upsert(_ station: RadioStation) throws {
        try db.write { db in
            try station.save(db)
        }
    }
}
