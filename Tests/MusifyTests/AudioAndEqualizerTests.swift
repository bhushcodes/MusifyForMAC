import XCTest
import AVFoundation
@testable import MusifyCore

@MainActor
final class AudioAndEqualizerTests: XCTestCase {
    func testEqualizerPresetsAndPersistence() async throws {
        let db = try DatabaseManager(inMemory: true)
        let settingsRepo = SettingsRepository(db: db.dbQueue)
        let eq = EqualizerService(db: db.dbQueue, settingsRepo: settingsRepo)
        await eq.loadPersistedState()

        XCTAssertFalse(eq.isEnabled)
        eq.setEnabled(true)
        XCTAssertTrue(eq.isEnabled)
        XCTAssertFalse(eq.eqNode.bypass)

        let rock = eq.presets.first { $0.id == "rock" }!
        eq.applyPreset(rock)
        XCTAssertEqual(eq.activePresetId, "rock")
        XCTAssertEqual(eq.bandGains[0], 5.0)
        XCTAssertEqual(eq.eqNode.bands[0].gain, 5.0, accuracy: 0.01)

        eq.setBassBoost(4.0)
        XCTAssertEqual(eq.eqNode.bands[0].gain, 9.0, accuracy: 0.01)

        await eq.saveCustomPreset(name: "My Custom")
        XCTAssertTrue(eq.presets.contains { $0.name == "My Custom" && !$0.isBuiltIn })

        eq.reset()
        XCTAssertEqual(eq.bandGains, Array(repeating: 0.0, count: 10))
        XCTAssertEqual(eq.bassBoostDb, 0.0)
    }

    func testLocalWAVPlaybackAndSeek() async throws {
        let wavURL = FileManager.default.temporaryDirectory.appendingPathComponent("musify_test_\(UUID().uuidString).wav")
        try createTestWAV(at: wavURL, durationSeconds: 2.0)
        defer { try? FileManager.default.removeItem(at: wavURL) }

        let db = try DatabaseManager(inMemory: true)
        let settingsRepo = SettingsRepository(db: db.dbQueue)
        let eq = EqualizerService(db: db.dbQueue, settingsRepo: settingsRepo)
        let engine = AudioEngine(equalizerService: eq)

        engine.loadAndPlay(url: wavURL)
        XCTAssertEqual(engine.state, .playing)
        XCTAssertEqual(engine.duration, 2.0, accuracy: 0.1)

        engine.seek(to: 1.0)
        XCTAssertEqual(engine.currentTime, 1.0, accuracy: 0.1)

        engine.pause()
        XCTAssertEqual(engine.state, .paused)

        engine.resume()
        XCTAssertEqual(engine.state, .playing)

        engine.stop()
        XCTAssertEqual(engine.state, .idle)
    }

    func testPlaybackQueueOperations() async throws {
        let db = try DatabaseManager(inMemory: true)
        let trackRepo = TrackRepository(db: db.dbQueue)
        let playlistRepo = PlaylistRepository(db: db.dbQueue)
        let settingsRepo = SettingsRepository(db: db.dbQueue)
        let eq = EqualizerService(db: db.dbQueue, settingsRepo: settingsRepo)
        let engine = AudioEngine(equalizerService: eq)
        let pm = ProviderManager(db: db.dbQueue)
        let sb = SponsorBlockService()
        let dm = DownloadManager(db: db.dbQueue, providerManager: pm, sponsorBlock: sb)
        let stats = ListeningStatsService(db: db.dbQueue)
        let lyrics = LyricsService(db: db.dbQueue)
        let np = NowPlayingService()

        let coord = PlaybackCoordinator(
            audioEngine: engine,
            providerManager: pm,
            downloadManager: dm,
            trackRepo: trackRepo,
            playlistRepo: playlistRepo,
            settingsRepo: settingsRepo,
            sponsorBlock: sb,
            statsService: stats,
            lyricsService: lyrics,
            nowPlayingService: np
        )
        coord.offlineMode = true

        let t1 = Track(id: "t1", title: "One", artist: "A", sourceType: .local)
        let t2 = Track(id: "t2", title: "Two", artist: "B", sourceType: .local)
        let t3 = Track(id: "t3", title: "Three", artist: "C", sourceType: .local)

        coord.playAll([t1, t2])
        XCTAssertEqual(coord.queue.map(\.id), ["t1", "t2"])
        XCTAssertEqual(coord.currentTrack?.id, "t1")

        coord.playNext(t3)
        XCTAssertEqual(coord.queue.map(\.id), ["t1", "t3", "t2"])

        coord.toggleShuffle()
        XCTAssertTrue(coord.isShuffle)

        coord.cycleRepeatMode()
        XCTAssertEqual(coord.repeatMode, .all)

        coord.removeFromQueue(at: 1)
        XCTAssertEqual(coord.queue.map(\.id), ["t1", "t2"])

        coord.clearQueue()
        XCTAssertTrue(coord.queue.isEmpty)
        XCTAssertNil(coord.currentTrack)
    }

    private func createTestWAV(at url: URL, durationSeconds: Double) throws {
        let sampleRate = 44100.0
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frameCount = AVAudioFrameCount(sampleRate * durationSeconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
    }
}
