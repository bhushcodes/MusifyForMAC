import XCTest
import AVFoundation
@testable import MusifyCore

final class YouTubeLiveTests: XCTestCase {
    func testLiveStreamResolutionWithVisionOS() async throws {
        let provider = YouTubeProvider()
        let track = Track(id: "yt:dQw4w9WgXcQ", ytid: "dQw4w9WgXcQ", title: "Never Gonna Give You Up", artist: "Rick Astley", sourceType: .youtube)
        let resolved = try await provider.resolveStream(for: track, quality: .high)
        XCTAssertTrue(resolved.url.absoluteString.contains("googlevideo.com") || resolved.url.absoluteString.contains("youtube.com"))

        var req = URLRequest(url: resolved.url)
        req.setValue("bytes=0-1023", forHTTPHeaderField: "Range")
        for (k, v) in resolved.headers {
            req.setValue(v, forHTTPHeaderField: k)
        }
        let (_, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        XCTAssertTrue((200...299).contains(status), "Expected 2xx stream response, got \(status)")
    }

    func testLiveSearchAndPlaylistBrowse() async throws {
        let yt = YouTubeProvider()
        let ytm = YouTubeMusicProvider()

        let ytBundle = try await yt.search(query: "blinding lights")
        print("YT search tracks: \(ytBundle.tracks.count), playlists: \(ytBundle.playlists.count)")
        XCTAssertFalse(ytBundle.tracks.isEmpty, "YouTube search returned 0 tracks")

        let ytmBundle = try await ytm.search(query: "blinding lights")
        print("YTM search tracks: \(ytmBundle.tracks.count), artists: \(ytmBundle.artists.count), albums: \(ytmBundle.albums.count)")
        XCTAssertFalse(ytmBundle.tracks.isEmpty, "YouTube Music search returned 0 tracks")

        let pl = try await yt.fetchPlaylistTracks(playlistId: "PLgzTt0k8mXzEk586ze4BjvDXR7c-TUSnx")
        print("YT playlist tracks: \(pl.tracks.count)")
        XCTAssertFalse(pl.tracks.isEmpty, "YouTube playlist browse returned 0 tracks")
    }

    @MainActor
    func testAVPlayerRemotePlayback() async throws {
        let yt = YouTubeProvider()
        let track = Track(id: "yt:dQw4w9WgXcQ", ytid: "dQw4w9WgXcQ", title: "Never Gonna Give You Up", artist: "Rick Astley", sourceType: .youtube)
        let resolved = try await yt.resolveStream(for: track, quality: .high)

        let db = try DatabaseManager(inMemory: true)
        let eq = EqualizerService(db: db.dbQueue, settingsRepo: SettingsRepository(db: db.dbQueue))
        let engine = AudioEngine(equalizerService: eq)

        engine.loadAndPlay(url: resolved.url, headers: resolved.headers, isLive: false)

        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(250))
            if engine.state == .playing {
                break
            }
            if case .error(let msg) = engine.state {
                XCTFail("AudioEngine failed: \(msg)")
                return
            }
        }
        XCTAssertEqual(engine.state, .playing, "AudioEngine did not reach .playing state; current state: \(engine.state)")
        engine.stop()
    }
}
