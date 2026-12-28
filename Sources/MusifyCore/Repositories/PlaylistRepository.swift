import Foundation
import GRDB

public actor PlaylistRepository {
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func fetchAllPlaylists() throws -> [Playlist] {
        try db.read { db in
            try Playlist.order(Column("updatedAt").desc).fetchAll(db)
        }
    }

    public func fetchPinnedPlaylists() throws -> [Playlist] {
        try db.read { db in
            try Playlist
                .filter(Column("isPinned") == true)
                .order(Column("pinOrder").asc)
                .limit(5)
                .fetchAll(db)
        }
    }

    public func savePlaylist(_ playlist: Playlist) throws {
        try db.write { db in
            try playlist.save(db)
        }
    }

    public func deletePlaylist(id: String) throws {
        try db.write { db in
            _ = try Playlist.deleteOne(db, key: id)
        }
    }

    public func fetchTracks(playlistId: String, sort: PlaylistSortOption = .default) throws -> [Track] {
        try db.read { db in
            let orderClause: String
            switch sort {
            case .default: orderClause = "pt.position ASC"
            case .title: orderClause = "tracks.title COLLATE NOCASE ASC"
            case .artist: orderClause = "tracks.artist COLLATE NOCASE ASC"
            case .dateAdded: orderClause = "pt.addedAt DESC"
            }
            let sql = """
            SELECT tracks.* FROM tracks
            INNER JOIN playlist_tracks pt ON pt.trackId = tracks.id
            WHERE pt.playlistId = ?
            ORDER BY \(orderClause)
            """
            return try Track.fetchAll(db, sql: sql, arguments: [playlistId])
        }
    }

    public func addTrack(_ track: Track, toPlaylist playlistId: String) throws {
        try db.write { db in
            try track.save(db)
            let maxPos = try Int.fetchOne(
                db,
                sql: "SELECT COALESCE(MAX(position), -1) FROM playlist_tracks WHERE playlistId = ?",
                arguments: [playlistId]
            ) ?? -1
            let entry = PlaylistTrack(playlistId: playlistId, trackId: track.id, position: maxPos + 1)
            try entry.save(db)
            try db.execute(sql: "UPDATE playlists SET updatedAt = ? WHERE id = ?", arguments: [Date(), playlistId])
        }
    }

    public func replaceTracks(_ tracks: [Track], inPlaylist playlistId: String) throws {
        try db.write { db in
            try db.execute(sql: "DELETE FROM playlist_tracks WHERE playlistId = ?", arguments: [playlistId])
            for (index, track) in tracks.enumerated() {
                try track.save(db)
                let entry = PlaylistTrack(playlistId: playlistId, trackId: track.id, position: index)
                try entry.insert(db)
            }
            try db.execute(sql: "UPDATE playlists SET updatedAt = ? WHERE id = ?", arguments: [Date(), playlistId])
        }
    }

    public func removeTrack(trackId: String, fromPlaylist playlistId: String) throws {
        try db.write { db in
            try db.execute(
                sql: "DELETE FROM playlist_tracks WHERE playlistId = ? AND trackId = ?",
                arguments: [playlistId, trackId]
            )
            try db.execute(sql: "UPDATE playlists SET updatedAt = ? WHERE id = ?", arguments: [Date(), playlistId])
        }
    }

    public func fetchFolders() throws -> [PlaylistFolder] {
        try db.read { db in
            try PlaylistFolder.order(Column("name").asc).fetchAll(db)
        }
    }

    public func saveFolder(_ folder: PlaylistFolder) throws {
        try db.write { db in
            try folder.save(db)
        }
    }

    public func deleteFolder(id: String) throws {
        try db.write { db in
            _ = try PlaylistFolder.deleteOne(db, key: id)
        }
    }

    public func fetchSmartRules(playlistId: String) throws -> [SmartPlaylistRule] {
        try db.read { db in
            try SmartPlaylistRule.filter(Column("playlistId") == playlistId).fetchAll(db)
        }
    }

    public func saveSmartRules(_ rules: [SmartPlaylistRule], playlistId: String) throws {
        try db.write { db in
            try db.execute(sql: "DELETE FROM smart_playlist_rules WHERE playlistId = ?", arguments: [playlistId])
            for rule in rules {
                try rule.insert(db)
            }
        }
    }
}
