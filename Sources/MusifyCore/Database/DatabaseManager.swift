import Foundation
import GRDB

public final class DatabaseManager: Sendable {
    public let dbQueue: DatabaseQueue
    public let databasePath: String

    public init(inMemory: Bool = false) throws {
        var config = Configuration()
        config.prepareDatabase { db in
            try db.execute(sql: "PRAGMA foreign_keys = ON")
        }

        if inMemory {
            self.databasePath = ":memory:"
            self.dbQueue = try DatabaseQueue(configuration: config)
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = appSupport.appendingPathComponent("Musify", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dbURL = dir.appendingPathComponent("musify.sqlite")
            self.databasePath = dbURL.path
            self.dbQueue = try DatabaseQueue(path: dbURL.path, configuration: config)
        }

        try migrator.migrate(dbQueue)
        try seedDefaultsIfNeeded()
    }

    public init(path: String) throws {
        var config = Configuration()
        config.prepareDatabase { db in
            try db.execute(sql: "PRAGMA foreign_keys = ON")
        }
        self.databasePath = path
        self.dbQueue = try DatabaseQueue(path: path, configuration: config)
        try migrator.migrate(dbQueue)
        try seedDefaultsIfNeeded()
    }

    private var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1_initial_schema") { db in
            try db.create(table: "tracks") { t in
                t.column("id", .text).primaryKey()
                t.column("ytid", .text).indexed()
                t.column("title", .text).notNull()
                t.column("artist", .text).notNull()
                t.column("album", .text)
                t.column("albumArtist", .text)
                t.column("durationMs", .integer)
                t.column("artworkUrl", .text)
                t.column("localPath", .text)
                t.column("bookmarkData", .blob)
                t.column("sourceType", .text).notNull()
                t.column("format", .text)
                t.column("bitrate", .integer)
                t.column("year", .integer)
                t.column("genre", .text)
                t.column("trackNumber", .integer)
                t.column("isLive", .boolean).notNull().defaults(to: false)
                t.column("dateAdded", .datetime).notNull()
            }

            try db.create(table: "artists") { t in
                t.column("id", .text).primaryKey()
                t.column("channelId", .text).notNull().unique()
                t.column("name", .text).notNull()
                t.column("artworkUrl", .text)
                t.column("description", .text)
                t.column("monthlyListeners", .text)
                t.column("isLiked", .boolean).notNull().defaults(to: false)
            }

            try db.create(table: "albums") { t in
                t.column("id", .text).primaryKey()
                t.column("browseId", .text).notNull().unique()
                t.column("title", .text).notNull()
                t.column("artist", .text).notNull()
                t.column("artworkUrl", .text)
                t.column("year", .text)
                t.column("isSingleOrEP", .boolean).notNull().defaults(to: false)
                t.column("isLiked", .boolean).notNull().defaults(to: false)
            }

            try db.create(table: "playlist_folders") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("createdAt", .datetime).notNull()
            }

            try db.create(table: "playlists") { t in
                t.column("id", .text).primaryKey()
                t.column("ytid", .text).indexed()
                t.column("title", .text).notNull()
                t.column("description", .text)
                t.column("artworkUrl", .text)
                t.column("artworkLocalPath", .text)
                t.column("sourceType", .text).notNull()
                t.column("folderId", .text).references("playlist_folders", onDelete: .setNull)
                t.column("isLiked", .boolean).notNull().defaults(to: false)
                t.column("isPinned", .boolean).notNull().defaults(to: false)
                t.column("pinOrder", .integer)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }

            try db.create(table: "playlist_tracks") { t in
                t.column("playlistId", .text).notNull().references("playlists", onDelete: .cascade)
                t.column("trackId", .text).notNull().references("tracks", onDelete: .cascade)
                t.column("position", .integer).notNull()
                t.column("addedAt", .datetime).notNull()
                t.primaryKey(["playlistId", "trackId"])
            }

            try db.create(table: "smart_playlist_rules") { t in
                t.column("id", .text).primaryKey()
                t.column("playlistId", .text).notNull().references("playlists", onDelete: .cascade)
                t.column("field", .text).notNull()
                t.column("op", .text).notNull()
                t.column("value", .text).notNull()
            }

            try db.create(table: "favorites") { t in
                t.column("trackId", .text).primaryKey().references("tracks", onDelete: .cascade)
                t.column("addedAt", .datetime).notNull()
            }

            try db.create(table: "listening_history") { t in
                t.column("id", .text).primaryKey()
                t.column("trackId", .text).notNull().references("tracks", onDelete: .cascade)
                t.column("playedAt", .datetime).notNull().indexed()
                t.column("durationListenedMs", .integer).notNull()
                t.column("qualifiedPlay", .boolean).notNull().defaults(to: false)
            }

            try db.create(table: "playback_queue") { t in
                t.column("position", .integer).primaryKey()
                t.column("trackId", .text).notNull().references("tracks", onDelete: .cascade)
                t.column("isCurrent", .boolean).notNull().defaults(to: false)
            }

            try db.create(table: "downloads") { t in
                t.column("trackId", .text).primaryKey().references("tracks", onDelete: .cascade)
                t.column("localFilePath", .text).notNull()
                t.column("artworkLocalPath", .text)
                t.column("sponsorSegmentsJson", .text)
                t.column("status", .text).notNull()
                t.column("progress", .double).notNull().defaults(to: 0)
                t.column("fileSizeBytes", .integer).notNull().defaults(to: 0)
                t.column("errorMessage", .text)
                t.column("downloadedAt", .datetime).notNull()
            }

            try db.create(table: "lyrics_cache") { t in
                t.column("cacheKey", .text).primaryKey()
                t.column("trackTitle", .text).notNull()
                t.column("artistName", .text).notNull()
                t.column("syncedLrc", .text)
                t.column("plainLyrics", .text)
                t.column("provider", .text).notNull()
                t.column("isManualEdit", .boolean).notNull().defaults(to: false)
                t.column("updatedAt", .datetime).notNull()
            }

            try db.create(table: "radio_stations") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("imageUrl", .text)
                t.column("streamUrl", .text).notNull()
                t.column("genre", .text).notNull()
                t.column("country", .text)
                t.column("isLiked", .boolean).notNull().defaults(to: false)
                t.column("lastPlayedAt", .datetime)
            }

            try db.create(table: "music_providers") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("isEnabled", .boolean).notNull().defaults(to: true)
                t.column("configJson", .text).notNull().defaults(to: "{}")
                t.column("updatedAt", .datetime).notNull()
            }

            try db.create(table: "equalizer_presets") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("isBuiltIn", .boolean).notNull().defaults(to: false)
                t.column("bandGainsJson", .text).notNull()
                t.column("bassBoostDb", .double).notNull().defaults(to: 0)
            }

            try db.create(table: "user_settings") { t in
                t.column("key", .text).primaryKey()
                t.column("valueJson", .text).notNull()
            }

            try db.create(table: "search_history") { t in
                t.column("query", .text).primaryKey()
                t.column("searchedAt", .datetime).notNull().indexed()
            }

            try db.create(table: "monitored_folders") { t in
                t.column("id", .text).primaryKey()
                t.column("path", .text).notNull().unique()
                t.column("bookmarkData", .blob).notNull()
                t.column("isAutoScanEnabled", .boolean).notNull().defaults(to: true)
                t.column("lastScannedAt", .datetime)
            }

            try db.create(table: "local_sync_peers") { t in
                t.column("deviceId", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("sharedSecretHex", .text).notNull()
                t.column("lastSeenAt", .datetime)
                t.column("lastSyncedAt", .datetime)
            }
        }

        migrator.registerMigration("v2_external_playlist_sync") { db in
            try db.alter(table: "playlists") { t in
                t.add(column: "externalSyncUrl", .text)
                t.add(column: "lastSyncedAt", .datetime)
            }
        }

        return migrator
    }

    private func seedDefaultsIfNeeded() throws {
        try dbQueue.write { db in
            let eqCount = try EqualizerPreset.fetchCount(db)
            if eqCount == 0 {
                for preset in EqualizerPreset.builtInPresets {
                    try preset.insert(db)
                }
            }

            let providerCount = try MusicProviderRecord.fetchCount(db)
            if providerCount == 0 {
                let defaults = [
                    MusicProviderRecord(id: "youtube", name: "YouTube", isEnabled: true),
                    MusicProviderRecord(id: "youtube_music", name: "YouTube Music", isEnabled: true),
                    MusicProviderRecord(id: "local", name: "Local Music", isEnabled: true),
                    MusicProviderRecord(id: "radio", name: "Internet Radio", isEnabled: true),
                ]
                for provider in defaults {
                    try provider.insert(db)
                }
            }
        }
    }

    public func backup(to destinationURL: URL) throws {
        let destQueue = try DatabaseQueue(path: destinationURL.path)
        try dbQueue.backup(to: destQueue)
    }

    public func resetAllData() throws {
        try dbQueue.write { db in
            try db.execute(sql: "DELETE FROM playback_queue")
            try db.execute(sql: "DELETE FROM listening_history")
            try db.execute(sql: "DELETE FROM favorites")
            try db.execute(sql: "DELETE FROM playlist_tracks")
            try db.execute(sql: "DELETE FROM smart_playlist_rules")
            try db.execute(sql: "DELETE FROM playlists")
            try db.execute(sql: "DELETE FROM playlist_folders")
            try db.execute(sql: "DELETE FROM downloads")
            try db.execute(sql: "DELETE FROM lyrics_cache")
            try db.execute(sql: "DELETE FROM search_history")
            try db.execute(sql: "DELETE FROM monitored_folders")
            try db.execute(sql: "DELETE FROM local_sync_peers")
            try db.execute(sql: "DELETE FROM tracks")
            try db.execute(sql: "DELETE FROM artists")
            try db.execute(sql: "DELETE FROM albums")
            try db.execute(sql: "DELETE FROM user_settings")
        }
    }
}
