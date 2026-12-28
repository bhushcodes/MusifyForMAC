import XCTest
@testable import MusifyCore

final class DatabaseTests: XCTestCase {
    func testDatabaseMigrationAndSeeding() async throws {
        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)

        let track = Track(id: "yt:abc123", ytid: "abc123", title: "Test Song", artist: "Test Artist", durationMs: 180_000, sourceType: .youtube)
        try await trackRepo.upsert(track)
        let fetched = try await trackRepo.fetch(id: "yt:abc123")
        XCTAssertEqual(fetched?.title, "Test Song")

        try await trackRepo.setFavorite(track: track, isFavorite: true)
        let isFav = try await trackRepo.isFavorite(trackId: "yt:abc123")
        XCTAssertTrue(isFav)
    }

    func testPlaylistAndQueuePersistence() async throws {
        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)
        let playlistRepo = PlaylistRepository(db: db.dbQueue)

        let t1 = Track(id: "t1", title: "Alpha", artist: "Artist A", sourceType: .local)
        let t2 = Track(id: "t2", title: "Beta", artist: "Artist B", sourceType: .local)
        let playlist = Playlist(id: "p1", title: "My Mix")
        try await playlistRepo.savePlaylist(playlist)
        try await playlistRepo.addTrack(t1, toPlaylist: "p1")
        try await playlistRepo.addTrack(t2, toPlaylist: "p1")

        let tracks = try await playlistRepo.fetchTracks(playlistId: "p1", sort: .default)
        XCTAssertEqual(tracks.map(\.id), ["t1", "t2"])

        try await trackRepo.saveQueue([t2, t1], currentIndex: 1)
        let queue = try await trackRepo.loadQueue()
        XCTAssertEqual(queue.tracks.map(\.id), ["t2", "t1"])
        XCTAssertEqual(queue.currentIndex, 1)
    }
}
