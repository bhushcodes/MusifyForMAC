import XCTest
@testable import MusifyCore

final class LyricsAndSponsorBlockTests: XCTestCase {
    func testLRCParserWithOffsetAndWordTags() {
        let lrc = """
        [offset:500]
        [00:10.00]First <00:10.20>line
        [00:05.50]Earlier line
        """
        let lines = LRCParser.parse(lrc)
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0].text, "Earlier line")
        XCTAssertEqual(lines[0].timestampMs, 6000) // 5500 + 500 offset
        XCTAssertEqual(lines[1].text, "First line")
        XCTAssertEqual(lines[1].timestampMs, 10500)
    }

    func testSponsorBlockSegmentMerging() {
        let segs = [
            SponsorSegment(category: "sponsor", startTime: 10, endTime: 25),
            SponsorSegment(category: "sponsor", startTime: 20, endTime: 35),
            SponsorSegment(category: "intro", startTime: 0, endTime: 5)
        ]
        let merged = SponsorBlockService.mergeSegments(segs)
        XCTAssertEqual(merged.count, 2)
        XCTAssertEqual(merged[0].startTime, 0)
        XCTAssertEqual(merged[0].endTime, 5)
        XCTAssertEqual(merged[1].startTime, 10)
        XCTAssertEqual(merged[1].endTime, 35)
    }

    @MainActor
    func testListeningStatsAndWrappedSummary() async throws {
        let db = try DatabaseManager(inMemory: true)
        let stats = ListeningStatsService(db: db.dbQueue)

        let track = Track(id: "yt:test1", ytid: "test1", title: "Anthem", artist: "Band X", durationMs: 180_000, sourceType: .youtube, genre: "Rock")
        let rec = ListeningHistoryRecord(trackId: track.id, playedAt: Date(), durationListenedMs: 120_000, qualifiedPlay: true)
        try await db.dbQueue.write { db in
            try track.save(db)
            try rec.insert(db)
        }

        await stats.refresh()
        XCTAssertEqual(stats.totalPlaysAllTime, 1)
        XCTAssertEqual(stats.totalMinutesAllTime, 2)

        let year = Calendar.current.component(.year, from: Date())
        let wrapped = stats.buildWrappedSummary(for: year)
        XCTAssertEqual(wrapped.totalTracksPlayed, 1)
        XCTAssertEqual(wrapped.topSongs.first?.track.title, "Anthem")
        XCTAssertEqual(wrapped.topArtists.first?.artist, "Band X")
    }
}
