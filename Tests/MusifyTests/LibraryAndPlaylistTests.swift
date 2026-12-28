import XCTest
import AVFoundation
@testable import MusifyCore

@MainActor
final class LibraryAndPlaylistTests: XCTestCase {
    func testPlaylistSharingRoundTrip() async throws {
        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)
        let playlistRepo = PlaylistRepository(db: db.dbQueue)
        let service = PlaylistService(playlistRepo: playlistRepo, trackRepo: trackRepo)

        let pl = await service.createPlaylist(title: "Road Trip", description: "Best hits")
        let t1 = Track(id: "yt:dQw4w9WgXcQ", ytid: "dQw4w9WgXcQ", title: "Track One", artist: "Artist 1", sourceType: .youtube)
        try await playlistRepo.addTrack(t1, toPlaylist: pl.id)

        let shareLink = await service.exportShareString(playlist: pl)
        XCTAssertNotNil(shareLink)
        XCTAssertTrue(shareLink!.hasPrefix("musify://playlist/"))

        let imported = await service.importShareString(shareLink!)
        XCTAssertEqual(imported?.title, "Road Trip")
        let importedTracks = try await playlistRepo.fetchTracks(playlistId: imported!.id)
        XCTAssertEqual(importedTracks.count, 1)
        XCTAssertEqual(importedTracks.first?.ytid, "dQw4w9WgXcQ")
    }

    func testSpotifyCSVParsing() async throws {
        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)
        let playlistRepo = PlaylistRepository(db: db.dbQueue)
        let playlistService = PlaylistService(playlistRepo: playlistRepo, trackRepo: trackRepo)
        let importer = SpotifyImportService(ytMusicProvider: YouTubeMusicProvider(), playlistService: playlistService, playlistRepo: playlistRepo)

        let csv = """
        Track Name,Artist Name,Album Name,Duration (ms)
        "Blinding Lights","The Weeknd","After Hours",200040
        "Starboy",The Weeknd,Starboy,230453
        """
        let rows = importer.parseCSV(csv)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[0].title, "Blinding Lights")
        XCTAssertEqual(rows[0].artist, "The Weeknd")
        XCTAssertEqual(rows[0].durationMs, 200040)
        XCTAssertEqual(rows[1].title, "Starboy")
    }

    func testLocalLibraryImport() async throws {
        let wavURL = FileManager.default.temporaryDirectory.appendingPathComponent("LocalTestSong_\(UUID().uuidString).wav")
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44100)!
        buffer.frameLength = 44100
        let file = try AVAudioFile(forWriting: wavURL, settings: format.settings)
        try file.write(from: buffer)
        defer { try? FileManager.default.removeItem(at: wavURL) }

        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)
        let localService = LocalLibraryService(db: db.dbQueue, trackRepo: trackRepo)

        let count = await localService.importFiles([wavURL])
        XCTAssertEqual(count, 1)
        XCTAssertEqual(localService.localTracks.count, 1)
        XCTAssertEqual(localService.localTracks.first?.format, "WAV")
    }

    func testSpotifyEmbedAndAppleMusicHTMLParsing() throws {
        XCTAssertEqual(
            SpotifyImportService.extractSpotifyPlaylistId(from: "https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M?si=abc"),
            "37i9dQZF1DXcBWIGoYBM5M"
        )
        XCTAssertEqual(
            SpotifyImportService.extractSpotifyPlaylistId(from: "spotify:playlist:12345"),
            "12345"
        )

        let spotifyHTML = """
        <html><body><script id="__NEXT_DATA__" type="application/json">{"props":{"pageProps":{"state":{"data":{"entity":{"name":"My Spotify Mix","visualIdentity":{"image":[{"url":"https://img.example/cover.jpg"}]},"trackList":[{"title":"Song A","subtitle":"Artist 1","duration":210000}]}}}}}}</script></body></html>
        """
        let spPayload = try SpotifyImportService.parseSpotifyEmbedHTML(spotifyHTML, playlistId: "abc")
        XCTAssertEqual(spPayload.title, "My Spotify Mix")
        XCTAssertEqual(spPayload.artworkUrl, "https://img.example/cover.jpg")
        XCTAssertEqual(spPayload.rows.count, 1)
        XCTAssertEqual(spPayload.rows[0].title, "Song A")
        XCTAssertEqual(spPayload.rows[0].artist, "Artist 1")

        let appleHTML = """
        <html><head><meta property="og:title" content="Apple Hits on Apple Music"><meta property="og:image" content="https://apple.example/art.jpg"></head><body><script type="application/json" id="serialized-server-data">{"data":[{"attributes":{"title":"Apple Song","artistName":"Apple Artist","duration":185000}}]}</script></body></html>
        """
        let amPayload = try SpotifyImportService.parseAppleMusicHTML(appleHTML, canonicalUrl: "https://music.apple.com/us/playlist/test/pl.1")
        XCTAssertEqual(amPayload.title, "Apple Hits")
        XCTAssertEqual(amPayload.artworkUrl, "https://apple.example/art.jpg")
        XCTAssertEqual(amPayload.rows.count, 1)
        XCTAssertEqual(amPayload.rows[0].title, "Apple Song")
        XCTAssertEqual(amPayload.rows[0].artist, "Apple Artist")
    }
}
