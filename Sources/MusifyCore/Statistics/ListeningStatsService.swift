import Foundation
import GRDB

@MainActor
public final class ListeningStatsService: ObservableObject {
    @Published public private(set) var totalMinutesAllTime: Int = 0
    @Published public private(set) var totalPlaysAllTime: Int = 0
    @Published public private(set) var monthlyRecaps: [MonthlyRecap] = []
    @Published public private(set) var topArtists: [ArtistPlaySummary] = []
    @Published public private(set) var genreDistribution: [GenreStat] = []

    private let db: DatabaseQueue
    private var activeTrack: Track?
    private var activeStartTime: Date?
    private var accumulatedMs: Int = 0

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func beginTracking(track: Track) {
        flushCurrentSession()
        guard track.sourceType != .radio else {
            activeTrack = nil
            return
        }
        activeTrack = track
        activeStartTime = Date()
        accumulatedMs = 0
    }

    public func pauseTracking() {
        guard let start = activeStartTime else { return }
        accumulatedMs += Int(Date().timeIntervalSince(start) * 1000)
        activeStartTime = nil
    }

    public func resumeTracking() {
        guard activeTrack != nil, activeStartTime == nil else { return }
        activeStartTime = Date()
    }

    public func flushCurrentSession() {
        if let start = activeStartTime {
            accumulatedMs += Int(Date().timeIntervalSince(start) * 1000)
            activeStartTime = nil
        }
        guard let track = activeTrack, accumulatedMs >= 1000 else {
            activeTrack = nil
            accumulatedMs = 0
            return
        }

        let totalDurationMs = track.durationMs ?? 0
        let thresholdMs = totalDurationMs > 0 && totalDurationMs < 60_000
            ? max(500, totalDurationMs / 2)
            : 30_000
        let qualified = accumulatedMs >= thresholdMs

        let record = ListeningHistoryRecord(
            trackId: track.id,
            playedAt: Date(),
            durationListenedMs: accumulatedMs,
            qualifiedPlay: qualified
        )
        let trackSnapshot = track
        activeTrack = nil
        accumulatedMs = 0

        Task {
            do {
                try await db.write { db in
                    try trackSnapshot.save(db)
                    try record.insert(db)
                }
                await refresh()
            } catch {
                await AppLogger.shared.log("Failed to record listening history: \(error)", level: .error, category: "Stats")
            }
        }
    }

    public func refresh() async {
        do {
            let result = try await db.read { db -> (Int, Int, [MonthlyRecap], [ArtistPlaySummary], [GenreStat]) in
                let totalMs = try Int.fetchOne(db, sql: "SELECT COALESCE(SUM(durationListenedMs), 0) FROM listening_history") ?? 0
                let totalPlays = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM listening_history WHERE qualifiedPlay = 1") ?? 0

                let artistRows = try Row.fetchAll(db, sql: """
                    SELECT t.artist, COUNT(h.id) AS plays, COALESCE(SUM(h.durationListenedMs), 0) AS ms
                    FROM listening_history h
                    INNER JOIN tracks t ON t.id = h.trackId
                    WHERE h.qualifiedPlay = 1
                    GROUP BY t.artist
                    ORDER BY plays DESC, ms DESC
                    LIMIT 20
                """)
                let artists = artistRows.map {
                    ArtistPlaySummary(artist: $0["artist"], playCount: $0["plays"], totalListenedSeconds: ($0["ms"] as Int) / 1000)
                }

                let genreRows = try Row.fetchAll(db, sql: """
                    SELECT COALESCE(NULLIF(t.genre, ''), 'Unknown') AS genre, COUNT(h.id) AS plays
                    FROM listening_history h
                    INNER JOIN tracks t ON t.id = h.trackId
                    WHERE h.qualifiedPlay = 1
                    GROUP BY genre
                    ORDER BY plays DESC
                    LIMIT 12
                """)
                let genres = genreRows.map {
                    GenreStat(genre: $0["genre"], count: $0["plays"])
                }

                let monthRows = try Row.fetchAll(db, sql: """
                    SELECT strftime('%Y-%m', playedAt) AS ym,
                           COALESCE(SUM(durationListenedMs), 0) AS ms
                    FROM listening_history
                    GROUP BY ym
                    ORDER BY ym DESC
                    LIMIT 12
                """)

                let monthFormatter = DateFormatter()
                monthFormatter.dateFormat = "yyyy-MM"
                let displayFormatter = DateFormatter()
                displayFormatter.dateFormat = "MMMM yyyy"

                var recaps: [MonthlyRecap] = []
                for mRow in monthRows {
                    guard let ym: String = mRow["ym"] else { continue }
                    let ms: Int = mRow["ms"]
                    let dateObj = monthFormatter.date(from: ym)
                    let title = dateObj.map { displayFormatter.string(from: $0) } ?? ym

                    let trackRows = try Row.fetchAll(db, sql: """
                        SELECT tracks.*, COUNT(h.id) AS playCount, COALESCE(SUM(h.durationListenedMs), 0) AS totalMs
                        FROM tracks
                        INNER JOIN listening_history h ON h.trackId = tracks.id
                        WHERE strftime('%Y-%m', h.playedAt) = ? AND h.qualifiedPlay = 1
                        GROUP BY tracks.id
                        ORDER BY playCount DESC, totalMs DESC
                        LIMIT 30
                    """, arguments: [ym])

                    let tracks = try trackRows.map { row in
                        TrackPlaySummary(
                            track: try Track(row: row),
                            playCount: row["playCount"],
                            totalListenedSeconds: (row["totalMs"] as Int) / 1000
                        )
                    }
                    recaps.append(MonthlyRecap(monthKey: ym, displayTitle: title, totalMinutes: ms / 60_000, topTracks: tracks))
                }

                return (totalMs / 60_000, totalPlays, recaps, artists, genres)
            }

            self.totalMinutesAllTime = result.0
            self.totalPlaysAllTime = result.1
            self.monthlyRecaps = result.2
            self.topArtists = result.3
            self.genreDistribution = result.4
        } catch {
            await AppLogger.shared.log("Failed to refresh stats: \(error)", level: .error, category: "Stats")
        }
    }

    public func buildWrappedSummary(for year: Int) -> WrappedSummary {
        let yearPrefix = "\(year)-"
        let yearMonths = monthlyRecaps.filter { $0.monthKey.hasPrefix(yearPrefix) }
        let totalMinutes = yearMonths.reduce(0) { $0 + $1.totalMinutes }
        let topMonth = yearMonths.max(by: { $0.totalMinutes < $1.totalMinutes })

        var songMap: [String: TrackPlaySummary] = [:]
        var artistMap: [String: ArtistPlaySummary] = [:]
        var totalTracks = 0

        for month in yearMonths {
            for item in month.topTracks {
                totalTracks += item.playCount
                if let existing = songMap[item.track.id] {
                    songMap[item.track.id] = TrackPlaySummary(
                        track: item.track,
                        playCount: existing.playCount + item.playCount,
                        totalListenedSeconds: existing.totalListenedSeconds + item.totalListenedSeconds
                    )
                } else {
                    songMap[item.track.id] = item
                }
                if let existingA = artistMap[item.track.artist] {
                    artistMap[item.track.artist] = ArtistPlaySummary(
                        artist: item.track.artist,
                        playCount: existingA.playCount + item.playCount,
                        totalListenedSeconds: existingA.totalListenedSeconds + item.totalListenedSeconds
                    )
                } else {
                    artistMap[item.track.artist] = ArtistPlaySummary(
                        artist: item.track.artist,
                        playCount: item.playCount,
                        totalListenedSeconds: item.totalListenedSeconds
                    )
                }
            }
        }

        let topSongs = songMap.values.sorted { $0.playCount > $1.playCount }.prefix(5)
        let topArtists = artistMap.values.sorted { $0.playCount > $1.playCount }.prefix(5)

        let repeatLevel: WrappedSummary.RepeatLevel
        if let first = topSongs.first {
            let secondPlays = topSongs.dropFirst().first?.playCount ?? 0
            if first.playCount >= 50 || first.playCount > secondPlays * 2 {
                repeatLevel = .takeover
            } else if first.playCount > secondPlays + 5 {
                repeatLevel = .clearFavorite
            } else if secondPlays > 0 && abs(first.playCount - secondPlays) <= 2 {
                repeatLevel = .neckAndNeck
            } else {
                repeatLevel = .soloFavorite
            }
        } else {
            repeatLevel = .soloFavorite
        }

        return WrappedSummary(
            year: year,
            totalMinutes: totalMinutes,
            totalTracksPlayed: totalTracks,
            topSongs: Array(topSongs),
            topArtists: Array(topArtists),
            topMonth: topMonth,
            repeatLevel: repeatLevel
        )
    }

    public func clearHistory() async {
        do {
            try await db.write { db in
                try db.execute(sql: "DELETE FROM listening_history")
            }
            await refresh()
        } catch {
            await AppLogger.shared.log("Failed to clear history: \(error)", level: .error, category: "Stats")
        }
    }
}
