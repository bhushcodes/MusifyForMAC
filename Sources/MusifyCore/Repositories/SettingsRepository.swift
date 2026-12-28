import Foundation
import GRDB

public actor SettingsRepository {
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func get<T: Codable>(_ key: String, default defaultValue: T) throws -> T {
        try db.read { db in
            guard let record = try UserSettingRecord.fetchOne(db, key: key),
                  let data = record.valueJson.data(using: .utf8),
                  let value = try? JSONDecoder().decode(T.self, from: data) else {
                return defaultValue
            }
            return value
        }
    }

    public func set<T: Codable>(_ key: String, value: T) throws {
        let data = try JSONEncoder().encode(value)
        guard let json = String(data: data, encoding: .utf8) else { return }
        try db.write { db in
            try UserSettingRecord(key: key, valueJson: json).save(db)
        }
    }

    public func fetchSearchHistory(limit: Int = 30) throws -> [String] {
        try db.read { db in
            try SearchHistoryRecord
                .order(Column("searchedAt").desc)
                .limit(limit)
                .fetchAll(db)
                .map(\.query)
        }
    }

    public func addSearchHistory(_ query: String) throws {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try db.write { db in
            try SearchHistoryRecord(query: trimmed, searchedAt: Date()).save(db)
        }
    }

    public func removeSearchHistory(_ query: String) throws {
        try db.write { db in
            _ = try SearchHistoryRecord.deleteOne(db, key: query)
        }
    }

    public func clearSearchHistory() throws {
        try db.write { db in
            try db.execute(sql: "DELETE FROM search_history")
        }
    }
}
