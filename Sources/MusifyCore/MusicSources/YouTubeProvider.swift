import Foundation

public actor YouTubeProvider: MusicProvider {
    public nonisolated let id = "youtube"
    public nonisolated let name = "YouTube"
    public nonisolated let capabilities: ProviderCapability = [
        .searchTracks, .searchAlbums, .searchPlaylists,
        .resolveStream, .fetchMetadata, .fetchRecommendations, .fetchPlaylist
    ]

    private struct StreamCacheEntry {
        let stream: ResolvedStream
        let cachedAt: Date
    }

    private struct InnertubeClient {
        let name: String
        let version: String
        let userAgent: String
        let deviceMake: String?
        let deviceModel: String?
        let osName: String?
        let osVersion: String?
        let clientHeaderId: String
    }

    private static let streamClients: [InnertubeClient] = [
        InnertubeClient(
            name: "VISIONOS",
            version: "1.02",
            userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
            deviceMake: "Apple",
            deviceModel: "RealityDevice17,1",
            osName: "visionOS",
            osVersion: "26.5.23O471",
            clientHeaderId: ""
        ),
        InnertubeClient(
            name: "IOS_PRODUCER",
            version: "0.147.945",
            userAgent: "com.google.ios.youtubeproducer/0.147.945 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)",
            deviceMake: "Apple",
            deviceModel: "iPhone16,2",
            osName: "iPhone",
            osVersion: "18.3.2.22D82",
            clientHeaderId: ""
        )
    ]

    private var streamCache: [String: StreamCacheEntry] = [:]
    private let cacheTTL: TimeInterval = 3 * 3600

    public init() {}

    public func suggestions(query: String) async throws -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://suggestqueries-clients6.youtube.com/complete/search?client=youtube&ds=yt&q=\(encoded)") else {
            return []
        }
        let session = await ProxyService.shared.makeURLSession(timeout: 8)
        let (data, _) = try await session.data(from: url)
        guard let raw = String(data: data, encoding: .utf8) else { return [] }
        // Response format: window.google.ac.h([...])
        guard let start = raw.firstIndex(of: "["), let end = raw.lastIndex(of: "]") else { return [] }
        let jsonSlice = String(raw[start...end])
        guard let jsonData = jsonSlice.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: jsonData) as? [Any],
              root.count > 1,
              let items = root[1] as? [[Any]] else {
            return []
        }
        return items.compactMap { $0.first as? String }
    }

    public func search(query: String) async throws -> SearchResultsBundle {
        let body: [String: Any] = [
            "context": webContext(),
            "query": query
        ]
        let json = try await postInnertube(urlString: "https://www.youtube.com/youtubei/v1/search?prettyPrint=false", body: body)
        var bundle = SearchResultsBundle()
        extractSearchResults(from: json, into: &bundle)
        return bundle
    }

    public func resolveStream(for track: Track, quality: AudioQuality) async throws -> ResolvedStream {
        guard let videoId = track.ytid ?? (track.id.hasPrefix("yt:") ? String(track.id.dropFirst(3)) : nil) else {
            throw ProviderError.streamUnavailable("Missing YouTube video ID")
        }

        let cacheKey = "\(videoId)_\(quality.rawValue)"
        if let entry = streamCache[cacheKey], Date().timeIntervalSince(entry.cachedAt) < cacheTTL {
            if let expires = entry.stream.expiresAt, expires.timeIntervalSinceNow > 60 {
                return entry.stream
            }
        }

        var lastError: Error = ProviderError.streamUnavailable("No playable audio streams found")
        for client in Self.streamClients {
            do {
                let resolved = try await fetchStreamWithClient(videoId: videoId, client: client, quality: quality)
                streamCache[cacheKey] = StreamCacheEntry(stream: resolved, cachedAt: Date())
                return resolved
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    public func fetchPlaylistTracks(playlistId: String) async throws -> (playlist: Playlist?, tracks: [Track]) {
        let browseId = playlistId.hasPrefix("VL") ? playlistId : "VL\(playlistId)"
        let body: [String: Any] = [
            "context": webContext(),
            "browseId": browseId
        ]
        let json = try await postInnertube(urlString: "https://www.youtube.com/youtubei/v1/browse?prettyPrint=false", body: body)
        var tracks: [Track] = []
        extractPlaylistTracks(from: json, into: &tracks)
        let title = extractPlaylistTitle(from: json) ?? "YouTube Playlist"
        let playlist = Playlist(id: "yt:\(playlistId)", ytid: playlistId, title: title, sourceType: .youtube)
        return (playlist, tracks)
    }

    public func fetchArtistProfile(channelId: String) async throws -> ArtistProfile {
        throw ProviderError.unsupportedOperation
    }

    public func fetchRelatedTracks(videoId: String) async throws -> [Track] {
        let body: [String: Any] = [
            "context": webContext(),
            "videoId": videoId
        ]
        let json = try await postInnertube(urlString: "https://www.youtube.com/youtubei/v1/next?prettyPrint=false", body: body)
        var tracks: [Track] = []
        extractRelatedTracks(from: json, into: &tracks)
        return tracks
    }

    // MARK: - Private Innertube Helpers

    private func fetchStreamWithClient(videoId: String, client: InnertubeClient, quality: AudioQuality) async throws -> ResolvedStream {
        var clientDict: [String: Any] = [
            "clientName": client.name,
            "clientVersion": client.version,
            "userAgent": client.userAgent,
            "hl": "en",
            "timeZone": "UTC",
            "utcOffsetMinutes": 0
        ]
        if let make = client.deviceMake { clientDict["deviceMake"] = make }
        if let model = client.deviceModel { clientDict["deviceModel"] = model }
        if let osName = client.osName { clientDict["osName"] = osName }
        if let osVersion = client.osVersion { clientDict["osVersion"] = osVersion }

        let body: [String: Any] = [
            "context": ["client": clientDict],
            "videoId": videoId,
            "contentCheckOk": true,
            "racyCheckOk": true
        ]

        var headers = [
            "User-Agent": client.userAgent
        ]
        if !client.clientHeaderId.isEmpty {
            headers["X-YouTube-Client-Name"] = client.clientHeaderId
            headers["X-YouTube-Client-Version"] = client.version
        }

        let json = try await postInnertube(
            urlString: "https://www.youtube.com/youtubei/v1/player?prettyPrint=false",
            body: body,
            extraHeaders: headers
        )

        guard let streamingData = json["streamingData"] as? [String: Any] else {
            throw ProviderError.streamUnavailable("Missing streamingData")
        }

        if let hlsUrlStr = streamingData["hlsManifestUrl"] as? String,
           let hlsUrl = URL(string: hlsUrlStr),
           (streamingData["adaptiveFormats"] as? [[String: Any]]) == nil {
            return ResolvedStream(url: hlsUrl, headers: ["User-Agent": client.userAgent], mimeType: "application/x-mpegURL")
        }

        let adaptive = (streamingData["adaptiveFormats"] as? [[String: Any]]) ?? []
        let audioFormats = adaptive.filter { fmt in
            guard let mime = fmt["mimeType"] as? String,
                  let urlStr = fmt["url"] as? String,
                  !urlStr.isEmpty else { return false }
            // Prefer mp4a/aac for native AVFoundation compatibility on macOS
            return mime.hasPrefix("audio/")
        }

        guard !audioFormats.isEmpty else {
            throw ProviderError.streamUnavailable("No direct audio-only streams in manifest")
        }

        let mp4aFormats = audioFormats.filter { ($0["mimeType"] as? String)?.contains("mp4a") == true }
        let candidates = mp4aFormats.isEmpty ? audioFormats : mp4aFormats
        let sorted = candidates.sorted { ($0["bitrate"] as? Int ?? 0) < ($1["bitrate"] as? Int ?? 0) }

        let chosen: [String: Any]
        switch quality {
        case .low: chosen = sorted.first!
        case .medium: chosen = sorted[sorted.count / 2]
        case .high: chosen = sorted.last!
        }

        guard let urlStr = chosen["url"] as? String, let streamUrl = URL(string: urlStr) else {
            throw ProviderError.streamUnavailable("Invalid stream URL")
        }

        var expiresAt: Date?
        if let comps = URLComponents(url: streamUrl, resolvingAgainstBaseURL: false),
           let expireStr = comps.queryItems?.first(where: { $0.name == "expire" })?.value,
           let expireEpoch = TimeInterval(expireStr) {
            expiresAt = Date(timeIntervalSince1970: expireEpoch)
        }

        return ResolvedStream(
            url: streamUrl,
            headers: ["User-Agent": client.userAgent],
            bitrate: chosen["bitrate"] as? Int,
            mimeType: chosen["mimeType"] as? String,
            expiresAt: expiresAt
        )
    }

    private func webContext() -> [String: Any] {
        [
            "client": [
                "clientName": "WEB",
                "clientVersion": "2.20250201.01.00",
                "hl": "en",
                "gl": "US"
            ]
        ]
    }

    private func postInnertube(urlString: String, body: [String: Any], extraHeaders: [String: String] = [:]) async throws -> [String: Any] {
        guard let url = URL(string: urlString) else { throw ProviderError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (k, v) in extraHeaders {
            request.setValue(v, forHTTPHeaderField: k)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let session = await ProxyService.shared.makeURLSession(timeout: 20)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ProviderError.networkError("HTTP \((response as? HTTPURLResponse)?.statusCode ?? -1)")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError.invalidResponse
        }
        return json
    }

    // MARK: - Recursive JSON Extractors

    private func extractSearchResults(from node: Any, into bundle: inout SearchResultsBundle) {
        if let dict = node as? [String: Any] {
            if let video = dict["videoRenderer"] as? [String: Any],
               let track = parseVideoRenderer(video) {
                bundle.tracks.append(track)
            } else if let playlist = dict["playlistRenderer"] as? [String: Any],
                      let pl = parsePlaylistRenderer(playlist) {
                bundle.playlists.append(pl)
            }
            for value in dict.values {
                extractSearchResults(from: value, into: &bundle)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractSearchResults(from: item, into: &bundle)
            }
        }
    }

    private func extractPlaylistTracks(from node: Any, into tracks: inout [Track]) {
        if let dict = node as? [String: Any] {
            if let renderer = dict["playlistVideoRenderer"] as? [String: Any],
               let track = parseVideoRenderer(renderer) {
                tracks.append(track)
            }
            for value in dict.values {
                extractPlaylistTracks(from: value, into: &tracks)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractPlaylistTracks(from: item, into: &tracks)
            }
        }
    }

    private func extractRelatedTracks(from node: Any, into tracks: inout [Track]) {
        if let dict = node as? [String: Any] {
            if let renderer = dict["compactVideoRenderer"] as? [String: Any],
               let track = parseVideoRenderer(renderer) {
                tracks.append(track)
            }
            for value in dict.values {
                extractRelatedTracks(from: value, into: &tracks)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractRelatedTracks(from: item, into: &tracks)
            }
        }
    }

    private func extractPlaylistTitle(from json: [String: Any]) -> String? {
        if let header = json["header"] as? [String: Any],
           let plHeader = header["playlistHeaderRenderer"] as? [String: Any],
           let title = extractText(plHeader["title"]) {
            return title
        }
        return nil
    }

    private func parseVideoRenderer(_ dict: [String: Any]) -> Track? {
        guard let videoId = dict["videoId"] as? String, !videoId.isEmpty else { return nil }
        let rawTitle = extractText(dict["title"]) ?? "Unknown Track"
        let rawArtist = extractText(dict["ownerText"]) ?? extractText(dict["shortBylineText"]) ?? extractText(dict["longBylineText"]) ?? "Unknown Artist"
        let artist = StringNormalizer.cleanArtistName(rawArtist)
        let title = StringNormalizer.cleanYouTubeTitle(rawTitle, artist: artist)
        let durationStr = extractText(dict["lengthText"])
        let durationMs = parseDurationMs(durationStr)
        let thumbUrl = extractBestThumbnail(dict["thumbnail"]) ?? "https://i.ytimg.com/vi/\(videoId)/hqdefault.jpg"

        return Track(
            id: "yt:\(videoId)",
            ytid: videoId,
            title: title,
            artist: artist,
            durationMs: durationMs,
            artworkUrl: thumbUrl,
            sourceType: .youtube
        )
    }

    private func parsePlaylistRenderer(_ dict: [String: Any]) -> Playlist? {
        guard let playlistId = dict["playlistId"] as? String,
              let title = extractText(dict["title"]) else { return nil }
        let thumb = extractBestThumbnail(dict["thumbnails"])
        return Playlist(id: "yt:\(playlistId)", ytid: playlistId, title: title, artworkUrl: thumb, sourceType: .youtube)
    }

    private func extractText(_ node: Any?) -> String? {
        guard let dict = node as? [String: Any] else { return nil }
        if let simple = dict["simpleText"] as? String { return simple }
        if let runs = dict["runs"] as? [[String: Any]] {
            return runs.compactMap { $0["text"] as? String }.joined()
        }
        return nil
    }

    private func extractBestThumbnail(_ node: Any?) -> String? {
        if let dict = node as? [String: Any],
           let thumbs = dict["thumbnails"] as? [[String: Any]],
           let last = thumbs.last?["url"] as? String {
            return last
        }
        if let arr = node as? [[String: Any]],
           let first = arr.first,
           let thumbs = first["thumbnails"] as? [[String: Any]],
           let last = thumbs.last?["url"] as? String {
            return last
        }
        return nil
    }

    private func parseDurationMs(_ text: String?) -> Int? {
        guard let text else { return nil }
        let parts = text.split(separator: ":").compactMap { Int($0) }
        switch parts.count {
        case 2: return (parts[0] * 60 + parts[1]) * 1000
        case 3: return (parts[0] * 3600 + parts[1] * 60 + parts[2]) * 1000
        default: return nil
        }
    }
}
