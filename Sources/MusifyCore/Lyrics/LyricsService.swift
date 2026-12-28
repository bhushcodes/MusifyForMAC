import Foundation
import GRDB

public enum LRCParser {
    public static func parse(_ lrcText: String) -> [LyricLine] {
        var offsetMs = 0
        var lines: [LyricLine] = []
        let tagRegex = try? NSRegularExpression(pattern: #"\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]"#)
        let offsetRegex = try? NSRegularExpression(pattern: #"\[offset:\s*([+-]?\d+)\]"#, options: .caseInsensitive)
        let wordTagRegex = try? NSRegularExpression(pattern: #"<\d{1,2}:\d{2}(?:[.:]\d{1,3})?>"#)

        for rawLine in lrcText.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }

            if let offsetRegex,
               let match = offsetRegex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let range = Range(match.range(at: 1), in: line),
               let parsedOffset = Int(line[range]) {
                offsetMs = parsedOffset
                continue
            }

            guard let tagRegex else { continue }
            let matches = tagRegex.matches(in: line, range: NSRange(line.startIndex..., in: line))
            if matches.isEmpty { continue }

            var text = tagRegex.stringByReplacingMatches(in: line, range: NSRange(line.startIndex..., in: line), withTemplate: "")
            if let wordTagRegex {
                text = wordTagRegex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
            }
            text = text.trimmingCharacters(in: .whitespaces)
            if text.isEmpty { continue }

            for match in matches {
                guard let minRange = Range(match.range(at: 1), in: line),
                      let secRange = Range(match.range(at: 2), in: line),
                      let min = Int(line[minRange]),
                      let sec = Int(line[secRange]) else { continue }
                var ms = 0
                if match.range(at: 3).location != NSNotFound,
                   let fracRange = Range(match.range(at: 3), in: line) {
                    let fracStr = String(line[fracRange])
                    if fracStr.count == 2 {
                        ms = (Int(fracStr) ?? 0) * 10
                    } else if fracStr.count == 1 {
                        ms = (Int(fracStr) ?? 0) * 100
                    } else {
                        ms = Int(fracStr.prefix(3)) ?? 0
                    }
                }
                let totalMs = max(0, (min * 60 + sec) * 1000 + ms + offsetMs)
                lines.append(LyricLine(timestampMs: totalMs, text: text))
            }
        }
        return lines.sorted { $0.timestampMs < $1.timestampMs }
    }
}

public actor LyricsService {
    private let db: DatabaseQueue

    public init(db: DatabaseQueue) {
        self.db = db
    }

    public func cacheKey(title: String, artist: String) -> String {
        let cleanT = StringNormalizer.stripDiacritics(StringNormalizer.cleanYouTubeTitle(title, artist: artist)).lowercased()
        let cleanA = StringNormalizer.stripDiacritics(StringNormalizer.cleanArtistName(artist)).lowercased()
        return "\(cleanA)::\(cleanT)"
    }

    public func fetchLyrics(for track: Track, forceRefresh: Bool = false) async -> LyricsResult? {
        let key = cacheKey(title: track.title, artist: track.artist)
        if !forceRefresh, let cached = try? await db.read({ db in try LyricsCacheRecord.fetchOne(db, key: key) }) {
            let synced = cached.syncedLrc.map(LRCParser.parse) ?? []
            let plain = cached.plainLyrics ?? synced.map(\.text).joined(separator: "\n")
            if !plain.isEmpty || !synced.isEmpty {
                return LyricsResult(syncedLines: synced, plainText: plain, provider: cached.provider, isManualEdit: cached.isManualEdit)
            }
        }

        let cleanTitle = StringNormalizer.cleanYouTubeTitle(track.title, artist: track.artist)
        let cleanArtist = StringNormalizer.cleanArtistName(track.artist)

        if let lrclib = await fetchFromLRCLib(title: cleanTitle, artist: cleanArtist, durationSeconds: track.durationSeconds) {
            await saveCache(key: key, title: cleanTitle, artist: cleanArtist, syncedLrc: lrclib.syncedLrc, plain: lrclib.plain, provider: "LRCLIB")
            let synced = lrclib.syncedLrc.map(LRCParser.parse) ?? []
            return LyricsResult(syncedLines: synced, plainText: lrclib.plain ?? "", provider: "LRCLIB")
        }

        if let ovh = await fetchFromLyricsOvh(title: cleanTitle, artist: cleanArtist) {
            await saveCache(key: key, title: cleanTitle, artist: cleanArtist, syncedLrc: nil, plain: ovh, provider: "lyrics.ovh")
            return LyricsResult(syncedLines: [], plainText: ovh, provider: "lyrics.ovh")
        }

        return nil
    }

    public func saveManualLyrics(for track: Track, text: String) async {
        let key = cacheKey(title: track.title, artist: track.artist)
        let isLRC = text.contains("[") && text.contains("]") && !LRCParser.parse(text).isEmpty
        let record = LyricsCacheRecord(
            cacheKey: key,
            trackTitle: track.title,
            artistName: track.artist,
            syncedLrc: isLRC ? text : nil,
            plainLyrics: text,
            provider: "Manual",
            isManualEdit: true,
            updatedAt: Date()
        )
        try? await db.write { db in
            try record.save(db)
        }
    }

    private func saveCache(key: String, title: String, artist: String, syncedLrc: String?, plain: String?, provider: String) async {
        let record = LyricsCacheRecord(
            cacheKey: key,
            trackTitle: title,
            artistName: artist,
            syncedLrc: syncedLrc,
            plainLyrics: plain,
            provider: provider,
            isManualEdit: false,
            updatedAt: Date()
        )
        try? await db.write { db in
            try record.save(db)
        }
    }

    private struct LRCLibItem: Decodable {
        let trackName: String?
        let artistName: String?
        let duration: Double?
        let plainLyrics: String?
        let syncedLyrics: String?
    }

    private func fetchFromLRCLib(title: String, artist: String, durationSeconds: TimeInterval) async -> (syncedLrc: String?, plain: String?)? {
        guard var comps = URLComponents(string: "https://lrclib.net/api/search") else { return nil }
        comps.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        guard let url = comps.url else { return nil }
        var req = URLRequest(url: url)
        req.setValue("MusifyMac/1.0", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 10

        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let items = try? JSONDecoder().decode([LRCLibItem].self, from: data),
              !items.isEmpty else {
            return nil
        }

        let best = items.max { a, b in
            scoreLRCLib(a, duration: durationSeconds) < scoreLRCLib(b, duration: durationSeconds)
        }
        guard let best else { return nil }
        if best.syncedLyrics == nil && best.plainLyrics == nil { return nil }
        return (best.syncedLyrics, best.plainLyrics ?? best.syncedLyrics)
    }

    private func scoreLRCLib(_ item: LRCLibItem, duration: TimeInterval) -> Int {
        var score = 0
        if item.syncedLyrics != nil { score += 5 }
        if duration > 0, let itemDur = item.duration {
            let diff = abs(duration - itemDur)
            if diff <= 2 { score += 6 }
            else if diff <= 5 { score += 3 }
            else if diff > 15 { score -= 5 }
        }
        return score
    }

    private struct OvhResponse: Decodable {
        let lyrics: String?
    }

    private func fetchFromLyricsOvh(title: String, artist: String) async -> String? {
        guard let a = artist.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let t = title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.lyrics.ovh/v1/\(a)/\(t)") else {
            return nil
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let decoded = try? JSONDecoder().decode(OvhResponse.self, from: data),
              let lyrics = decoded.lyrics?.trimmingCharacters(in: .whitespacesAndNewlines),
              !lyrics.isEmpty else {
            return nil
        }
        return lyrics
    }
}
