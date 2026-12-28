import Foundation

public struct SpotifyCSVRow: Sendable {
    public let title: String
    public let artist: String
    public let album: String?
    public let durationMs: Int?

    public init(title: String, artist: String, album: String? = nil, durationMs: Int? = nil) {
        self.title = title
        self.artist = artist
        self.album = album
        self.durationMs = durationMs
    }
}

public struct ExternalPlaylistPayload: Sendable {
    public let title: String
    public let artworkUrl: String?
    public let sourceLabel: String
    public let canonicalUrl: String
    public let rows: [SpotifyCSVRow]
}

public struct SpotifyImportReport: Sendable {
    public let playlist: Playlist
    public let matchedCount: Int
    public let unmatchedTracks: [SpotifyCSVRow]
}

public enum PlaylistImportError: LocalizedError, Sendable {
    case invalidURL
    case noTracksFound(String)
    case networkError(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Please enter a valid Spotify or Apple Music playlist URL."
        case .noTracksFound(let source): return "Could not find any tracks in that \(source) playlist. Make sure it is public."
        case .networkError(let msg): return "Network error: \(msg)"
        }
    }
}

@MainActor
public final class SpotifyImportService: ObservableObject {
    @Published public private(set) var isImporting = false
    @Published public private(set) var progress: Double = 0
    @Published public private(set) var statusMessage: String = ""

    private let ytMusicProvider: YouTubeMusicProvider
    private let playlistService: PlaylistService
    private let playlistRepo: PlaylistRepository

    public init(ytMusicProvider: YouTubeMusicProvider, playlistService: PlaylistService, playlistRepo: PlaylistRepository) {
        self.ytMusicProvider = ytMusicProvider
        self.playlistService = playlistService
        self.playlistRepo = playlistRepo
    }

    // MARK: - URL Copy & Sync (Spotify + Apple Music)

    public func importFromURL(_ urlString: String, customName: String? = nil, existingPlaylist: Playlist? = nil) async throws -> SpotifyImportReport {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw PlaylistImportError.invalidURL }

        isImporting = true
        progress = 0.05
        statusMessage = "Fetching playlist metadata..."
        defer { isImporting = false }

        let payload: ExternalPlaylistPayload
        if let spotifyId = Self.extractSpotifyPlaylistId(from: trimmed) {
            payload = try await fetchSpotifyPlaylist(playlistId: spotifyId)
        } else if trimmed.lowercased().contains("music.apple.com"), let url = URL(string: trimmed) {
            payload = try await fetchAppleMusicPlaylist(url: url)
        } else {
            throw PlaylistImportError.invalidURL
        }

        guard !payload.rows.isEmpty else {
            throw PlaylistImportError.noTracksFound(payload.sourceLabel)
        }

        let (matched, unmatched) = await matchRows(payload.rows)

        let chosenName = customName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = (chosenName?.isEmpty == false ? chosenName! : payload.title)

        let playlist: Playlist
        if var existing = existingPlaylist {
            existing.title = finalTitle
            existing.artworkUrl = payload.artworkUrl ?? existing.artworkUrl
            existing.externalSyncUrl = payload.canonicalUrl
            existing.lastSyncedAt = Date()
            existing.updatedAt = Date()
            try? await playlistRepo.savePlaylist(existing)
            playlist = existing
        } else {
            let created = Playlist(
                title: finalTitle,
                description: "Synced from \(payload.sourceLabel)",
                artworkUrl: payload.artworkUrl,
                sourceType: .custom,
                externalSyncUrl: payload.canonicalUrl,
                lastSyncedAt: Date()
            )
            try? await playlistRepo.savePlaylist(created)
            playlist = created
        }

        try? await playlistRepo.replaceTracks(matched, inPlaylist: playlist.id)
        await playlistService.refresh()

        statusMessage = "Synced '\(playlist.title)': \(matched.count) matched, \(unmatched.count) unmatched."
        return SpotifyImportReport(playlist: playlist, matchedCount: matched.count, unmatchedTracks: unmatched)
    }

    public func syncPlaylist(_ playlist: Playlist) async throws -> SpotifyImportReport? {
        guard let syncUrl = playlist.externalSyncUrl, !syncUrl.isEmpty else { return nil }
        return try await importFromURL(syncUrl, customName: playlist.title, existingPlaylist: playlist)
    }

    public func syncAllExternalPlaylists() async -> Int {
        let targets = playlistService.playlists.filter { $0.externalSyncUrl != nil }
        var syncedCount = 0
        for pl in targets {
            if (try? await syncPlaylist(pl)) != nil {
                syncedCount += 1
            }
        }
        return syncedCount
    }

    // MARK: - Spotify Public Embed Parser

    public nonisolated static func extractSpotifyPlaylistId(from input: String) -> String? {
        if input.hasPrefix("spotify:playlist:") {
            let id = String(input.dropFirst("spotify:playlist:".count))
            return id.isEmpty ? nil : id
        }
        guard let url = URL(string: input),
              url.host?.lowercased().contains("spotify.com") == true else {
            return nil
        }
        let comps = url.pathComponents
        if let idx = comps.firstIndex(of: "playlist"), idx + 1 < comps.count {
            let id = comps[idx + 1]
            return id.isEmpty ? nil : id
        }
        return nil
    }

    private func fetchSpotifyPlaylist(playlistId: String) async throws -> ExternalPlaylistPayload {
        guard let embedURL = URL(string: "https://open.spotify.com/embed/playlist/\(playlistId)") else {
            throw PlaylistImportError.invalidURL
        }
        let html = try await fetchHTML(url: embedURL)
        return try Self.parseSpotifyEmbedHTML(html, playlistId: playlistId)
    }

    public nonisolated static func parseSpotifyEmbedHTML(_ html: String, playlistId: String) throws -> ExternalPlaylistPayload {
        let pattern = #"<script id="__NEXT_DATA__" type="application/json">(.*?)</script>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html),
              let data = String(html[range]).data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let props = root["props"] as? [String: Any],
              let pageProps = props["pageProps"] as? [String: Any],
              let state = pageProps["state"] as? [String: Any],
              let stateData = state["data"] as? [String: Any],
              let entity = stateData["entity"] as? [String: Any] else {
            throw PlaylistImportError.noTracksFound("Spotify")
        }

        let title = (entity["name"] as? String) ?? "Spotify Playlist"
        var artworkUrl: String?
        if let visual = entity["visualIdentity"] as? [String: Any],
           let images = visual["image"] as? [[String: Any]] {
            artworkUrl = images.first?["url"] as? String
        } else if let coverArt = entity["coverArt"] as? [String: Any],
                  let sources = coverArt["sources"] as? [[String: Any]] {
            artworkUrl = sources.first?["url"] as? String
        }

        let rawTracks = (entity["trackList"] as? [[String: Any]]) ?? []
        let rows: [SpotifyCSVRow] = rawTracks.compactMap { item in
            guard let trackTitle = item["title"] as? String, !trackTitle.isEmpty else { return nil }
            let rawArtist = (item["subtitle"] as? String) ?? ""
            let artist = rawArtist.replacingOccurrences(of: "\u{00A0}", with: " ")
            let duration = item["duration"] as? Int
            return SpotifyCSVRow(title: trackTitle, artist: artist, durationMs: duration)
        }

        return ExternalPlaylistPayload(
            title: title,
            artworkUrl: artworkUrl,
            sourceLabel: "Spotify",
            canonicalUrl: "https://open.spotify.com/playlist/\(playlistId)",
            rows: rows
        )
    }

    // MARK: - Apple Music Public Page Parser

    private func fetchAppleMusicPlaylist(url: URL) async throws -> ExternalPlaylistPayload {
        let html = try await fetchHTML(url: url)
        return try Self.parseAppleMusicHTML(html, canonicalUrl: url.absoluteString)
    }

    public nonisolated static func parseAppleMusicHTML(_ html: String, canonicalUrl: String) throws -> ExternalPlaylistPayload {
        let title = extractMetaContent(html: html, key: "apple:title")
            ?? extractMetaContent(html: html, key: "og:title")?.replacingOccurrences(of: " on Apple Music", with: "")
            ?? "Apple Music Playlist"
        let artworkUrl = extractMetaContent(html: html, key: "og:image")

        let pattern = #"<script[^>]*id="serialized-server-data"[^>]*>(.*?)</script>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html),
              let data = String(html[range]).data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) else {
            throw PlaylistImportError.noTracksFound("Apple Music")
        }

        var rows: [SpotifyCSVRow] = []
        var seen = Set<String>()
        extractAppleMusicTracks(from: json, into: &rows, seen: &seen)

        return ExternalPlaylistPayload(
            title: title,
            artworkUrl: artworkUrl,
            sourceLabel: "Apple Music",
            canonicalUrl: canonicalUrl,
            rows: rows
        )
    }

    private nonisolated static func extractAppleMusicTracks(from node: Any, into rows: inout [SpotifyCSVRow], seen: inout Set<String>) {
        if let dict = node as? [String: Any] {
            if let title = dict["title"] as? String,
               let artist = dict["artistName"] as? String,
               !title.isEmpty, !artist.isEmpty {
                let key = "\(title.lowercased())::\(artist.lowercased())"
                if !seen.contains(key) {
                    seen.insert(key)
                    let dur = dict["duration"] as? Int
                    rows.append(SpotifyCSVRow(title: title, artist: artist, durationMs: dur))
                }
            }
            for value in dict.values {
                extractAppleMusicTracks(from: value, into: &rows, seen: &seen)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractAppleMusicTracks(from: item, into: &rows, seen: &seen)
            }
        }
    }

    private nonisolated static func extractMetaContent(html: String, key: String) -> String? {
        let escaped = NSRegularExpression.escapedPattern(for: key)
        let pattern = #"<meta[^>]+(?:name|property)="\#(escaped)"[^>]+content="([^"]+)""#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html) else {
            return nil
        }
        return String(html[range])
    }

    private func fetchHTML(url: URL) async throws -> String {
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let html = String(data: data, encoding: .utf8) else {
            throw PlaylistImportError.networkError("HTTP \((response as? HTTPURLResponse)?.statusCode ?? -1)")
        }
        return html
    }

    // MARK: - CSV Parsing & Track Matching

    public func parseCSV(_ text: String) -> [SpotifyCSVRow] {
        let lines = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else { return [] }

        let headers = parseCSVLine(lines[0]).map { $0.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }
        let titleIdx = headers.firstIndex(where: { $0.contains("track") || $0.contains("song") || $0 == "title" || $0 == "name" }) ?? 0
        let artistIdx = headers.firstIndex(where: { $0.contains("artist") }) ?? (headers.count > 1 ? 1 : 0)
        let albumIdx = headers.firstIndex(where: { $0.contains("album") })
        let durationIdx = headers.firstIndex(where: { $0.contains("duration") })

        var rows: [SpotifyCSVRow] = []
        for line in lines.dropFirst() {
            let cols = parseCSVLine(line)
            guard titleIdx < cols.count, artistIdx < cols.count else { continue }
            let title = cols[titleIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            let artist = cols[artistIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }
            let album = albumIdx.flatMap { $0 < cols.count ? cols[$0] : nil }
            let durMs = durationIdx.flatMap { $0 < cols.count ? Int(cols[$0]) : nil }
            rows.append(SpotifyCSVRow(title: title, artist: artist, album: album, durationMs: durMs))
        }
        return rows
    }

    public func importCSV(_ csvText: String, playlistName: String) async -> SpotifyImportReport? {
        let rows = parseCSV(csvText)
        guard !rows.isEmpty else { return nil }

        isImporting = true
        progress = 0
        statusMessage = "Matching \(rows.count) tracks..."
        defer { isImporting = false }

        let (matched, unmatched) = await matchRows(rows)

        let finalName = playlistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Imported Playlist" : playlistName
        let playlist = await playlistService.createPlaylist(title: finalName, description: "Imported from CSV")
        try? await playlistRepo.replaceTracks(matched, inPlaylist: playlist.id)
        await playlistService.refresh()

        statusMessage = "Done: \(matched.count) matched, \(unmatched.count) unmatched."
        return SpotifyImportReport(playlist: playlist, matchedCount: matched.count, unmatchedTracks: unmatched)
    }

    private func matchRows(_ rows: [SpotifyCSVRow]) async -> ([Track], [SpotifyCSVRow]) {
        var matched: [Track] = []
        var unmatched: [SpotifyCSVRow] = []

        for (idx, row) in rows.enumerated() {
            if let track = await ytMusicProvider.searchSongMatch(title: row.title, artist: row.artist, durationMs: row.durationMs) {
                matched.append(track)
            } else {
                unmatched.append(row)
            }
            progress = Double(idx + 1) / Double(rows.count)
            statusMessage = "Matching \(idx + 1) of \(rows.count) (\(matched.count) matched)..."
            if (idx + 1) % 12 == 0 {
                try? await Task.sleep(for: .milliseconds(150))
            }
        }
        return (matched, unmatched)
    }

    private func parseCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        for char in line {
            if char == "\"" {
                inQuotes.toggle()
            } else if char == "," && !inQuotes {
                result.append(current)
                current = ""
            } else {
                current.append(char)
            }
        }
        result.append(current)
        return result
    }
}
