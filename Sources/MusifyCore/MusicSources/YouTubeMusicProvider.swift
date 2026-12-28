import Foundation

public actor YouTubeMusicProvider: MusicProvider {
    public nonisolated let id = "youtube_music"
    public nonisolated let name = "YouTube Music"
    public nonisolated let capabilities: ProviderCapability = [
        .searchTracks, .searchAlbums, .searchArtists,
        .fetchArtistProfile, .fetchPlaylist, .fetchMetadata
    ]

    public init() {}

    public func search(query: String) async throws -> SearchResultsBundle {
        async let songs = searchSongs(query: query)
        async let artists = searchArtists(query: query)
        async let albums = searchAlbums(query: query)

        return SearchResultsBundle(
            tracks: (try? await songs) ?? [],
            albums: (try? await albums) ?? [],
            artists: (try? await artists) ?? [],
            playlists: []
        )
    }

    public func suggestions(query: String) async throws -> [String] {
        []
    }

    public func resolveStream(for track: Track, quality: AudioQuality) async throws -> ResolvedStream {
        throw ProviderError.unsupportedOperation
    }

    public func fetchPlaylistTracks(playlistId: String) async throws -> (playlist: Playlist?, tracks: [Track]) {
        let browseId = playlistId.hasPrefix("MPREb_") ? playlistId : (playlistId.hasPrefix("VL") ? playlistId : "VL\(playlistId)")
        let json = try await postMusic(endpoint: "browse", body: ["browseId": browseId])
        var tracks: [Track] = []
        extractMusicTracks(from: json, into: &tracks)
        return (nil, tracks)
    }

    public func fetchArtistProfile(channelId: String) async throws -> ArtistProfile {
        let json = try await postMusic(endpoint: "browse", body: ["browseId": channelId])
        var name = "Artist"
        var description: String?
        var monthlyListeners: String?
        var artworkUrl: String?

        if let header = json["header"] as? [String: Any],
           let immersive = (header["musicImmersiveHeaderRenderer"] ?? header["musicVisualHeaderRenderer"]) as? [String: Any] {
            name = extractRunsText(immersive["title"]) ?? name
            description = extractRunsText(immersive["description"])
            monthlyListeners = extractRunsText(immersive["monthlyListenerCount"])
            artworkUrl = extractBestThumbnail(immersive["thumbnail"])
        }

        var topSongs: [Track] = []
        var albums: [Album] = []
        var singles: [Album] = []
        var relatedArtists: [Artist] = []

        extractMusicTracks(from: json, into: &topSongs)
        extractArtistShelves(from: json, artistName: name, albums: &albums, singles: &singles, related: &relatedArtists)

        let artist = Artist(
            id: "ytm:\(channelId)",
            channelId: channelId,
            name: name,
            artworkUrl: artworkUrl,
            description: description,
            monthlyListeners: monthlyListeners
        )
        return ArtistProfile(
            artist: artist,
            topSongs: Array(topSongs.prefix(20)),
            albums: albums,
            singlesAndEPs: singles,
            relatedArtists: relatedArtists
        )
    }

    public func fetchRelatedTracks(videoId: String) async throws -> [Track] {
        []
    }

    public func searchSongMatch(title: String, artist: String, durationMs: Int? = nil) async -> Track? {
        let query = "\(title) \(artist)".trimmingCharacters(in: .whitespacesAndNewlines)
        guard let candidates = try? await searchSongs(query: query), !candidates.isEmpty else {
            return nil
        }
        let targetTitle = StringNormalizer.stripDiacritics(title).lowercased()
        let targetArtist = StringNormalizer.stripDiacritics(artist).lowercased()

        let scored = candidates.map { candidate -> (Track, Int) in
            var score = 0
            let cTitle = StringNormalizer.stripDiacritics(candidate.title).lowercased()
            let cArtist = StringNormalizer.stripDiacritics(candidate.artist).lowercased()
            if cTitle == targetTitle { score += 10 }
            else if cTitle.contains(targetTitle) || targetTitle.contains(cTitle) { score += 5 }
            if cArtist.contains(targetArtist) || targetArtist.contains(cArtist) { score += 6 }
            if let durationMs, let cDur = candidate.durationMs {
                let diff = abs(durationMs - cDur)
                if diff <= 3000 { score += 4 }
                else if diff <= 10_000 { score += 1 }
                else if diff > 25_000 { score -= 3 }
            }
            return (candidate, score)
        }
        return scored.max(by: { $0.1 < $1.1 })?.0
    }

    // MARK: - Private Innertube Music Helpers

    private func searchSongs(query: String) async throws -> [Track] {
        let json = try await postMusic(endpoint: "search", body: [
            "query": query,
            "params": "EgWKAQIIAWoMEAMQBBAJEAoQBRAV" // Songs filter
        ])
        var tracks: [Track] = []
        extractMusicTracks(from: json, into: &tracks)
        return tracks
    }

    private func searchArtists(query: String) async throws -> [Artist] {
        let json = try await postMusic(endpoint: "search", body: [
            "query": query,
            "params": "EgWKAQIgAWoMEAMQBBAJEAoQBRAV" // Artists filter
        ])
        var artists: [Artist] = []
        extractMusicArtists(from: json, into: &artists)
        return Array(artists.prefix(5))
    }

    private func searchAlbums(query: String) async throws -> [Album] {
        let json = try await postMusic(endpoint: "search", body: [
            "query": query,
            "params": "EgWKAQIYAWoMEAMQBBAJEAoQBRAV" // Albums filter
        ])
        var albums: [Album] = []
        extractMusicAlbums(from: json, into: &albums)
        return Array(albums.prefix(8))
    }

    private func postMusic(endpoint: String, body: [String: Any]) async throws -> [String: Any] {
        guard let url = URL(string: "https://music.youtube.com/youtubei/v1/\(endpoint)?prettyPrint=false") else {
            throw ProviderError.invalidResponse
        }
        var fullBody = body
        fullBody["context"] = [
            "client": [
                "clientName": "WEB_REMIX",
                "clientVersion": "1.20250201.01.00",
                "hl": "en",
                "gl": "US"
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("https://music.youtube.com", forHTTPHeaderField: "Origin")
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: fullBody)

        let session = await ProxyService.shared.makeURLSession(timeout: 20)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError.invalidResponse
        }
        return json
    }

    private func extractMusicTracks(from node: Any, into tracks: inout [Track]) {
        if let dict = node as? [String: Any] {
            if let item = dict["musicResponsiveListItemRenderer"] as? [String: Any],
               let track = parseMusicListItem(item) {
                tracks.append(track)
            }
            for value in dict.values {
                extractMusicTracks(from: value, into: &tracks)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractMusicTracks(from: item, into: &tracks)
            }
        }
    }

    private func extractMusicArtists(from node: Any, into artists: inout [Artist]) {
        if let dict = node as? [String: Any] {
            if let item = dict["musicResponsiveListItemRenderer"] as? [String: Any],
               let nav = item["navigationEndpoint"] as? [String: Any],
               let browse = nav["browseEndpoint"] as? [String: Any],
               let channelId = browse["browseId"] as? String,
               channelId.hasPrefix("UC") {
                let name = extractColumnText(item, column: 0) ?? "Artist"
                let subs = extractColumnText(item, column: 1)
                let thumb = extractBestThumbnail(item["thumbnail"])
                artists.append(Artist(id: "ytm:\(channelId)", channelId: channelId, name: name, artworkUrl: thumb, monthlyListeners: subs))
            }
            for value in dict.values {
                extractMusicArtists(from: value, into: &artists)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractMusicArtists(from: item, into: &artists)
            }
        }
    }

    private func extractMusicAlbums(from node: Any, into albums: inout [Album]) {
        if let dict = node as? [String: Any] {
            if let item = dict["musicResponsiveListItemRenderer"] as? [String: Any],
               let nav = item["navigationEndpoint"] as? [String: Any],
               let browse = nav["browseEndpoint"] as? [String: Any],
               let browseId = browse["browseId"] as? String,
               browseId.hasPrefix("MPREb_") {
                let title = extractColumnText(item, column: 0) ?? "Album"
                let artist = extractColumnText(item, column: 1) ?? "Artist"
                let thumb = extractBestThumbnail(item["thumbnail"])
                albums.append(Album(id: "ytm:\(browseId)", browseId: browseId, title: title, artist: artist, artworkUrl: thumb))
            }
            for value in dict.values {
                extractMusicAlbums(from: value, into: &albums)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractMusicAlbums(from: item, into: &albums)
            }
        }
    }

    private func extractArtistShelves(from node: Any, artistName: String, albums: inout [Album], singles: inout [Album], related: inout [Artist]) {
        if let dict = node as? [String: Any] {
            if let twoRow = dict["musicTwoRowItemRenderer"] as? [String: Any],
               let nav = twoRow["navigationEndpoint"] as? [String: Any],
               let browse = nav["browseEndpoint"] as? [String: Any],
               let browseId = browse["browseId"] as? String {
                let title = extractRunsText(twoRow["title"]) ?? ""
                let subtitle = extractRunsText(twoRow["subtitle"]) ?? ""
                let thumb = extractBestThumbnail(twoRow["thumbnailRenderer"])
                if browseId.hasPrefix("MPREb_") {
                    let isSingle = subtitle.localizedCaseInsensitiveContains("Single") || subtitle.localizedCaseInsensitiveContains("EP")
                    let album = Album(id: "ytm:\(browseId)", browseId: browseId, title: title, artist: artistName, artworkUrl: thumb, year: subtitle, isSingleOrEP: isSingle)
                    if isSingle { singles.append(album) } else { albums.append(album) }
                } else if browseId.hasPrefix("UC") {
                    related.append(Artist(id: "ytm:\(browseId)", channelId: browseId, name: title, artworkUrl: thumb, monthlyListeners: subtitle))
                }
            }
            for value in dict.values {
                extractArtistShelves(from: value, artistName: artistName, albums: &albums, singles: &singles, related: &related)
            }
        } else if let array = node as? [Any] {
            for item in array {
                extractArtistShelves(from: item, artistName: artistName, albums: &albums, singles: &singles, related: &related)
            }
        }
    }

    private func parseMusicListItem(_ item: [String: Any]) -> Track? {
        guard let playlistItemData = item["playlistItemData"] as? [String: Any],
              let videoId = playlistItemData["videoId"] as? String, !videoId.isEmpty else {
            return nil
        }
        let title = extractColumnText(item, column: 0) ?? "Unknown Track"
        let artist = extractColumnText(item, column: 1) ?? "Unknown Artist"
        let thumb = extractBestThumbnail(item["thumbnail"]) ?? "https://i.ytimg.com/vi/\(videoId)/hqdefault.jpg"

        return Track(
            id: "yt:\(videoId)",
            ytid: videoId,
            title: title,
            artist: artist,
            artworkUrl: thumb,
            sourceType: .youtubeMusic
        )
    }

    private func extractColumnText(_ item: [String: Any], column: Int) -> String? {
        guard let cols = item["flexColumns"] as? [[String: Any]],
              column < cols.count,
              let renderer = cols[column]["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any] else {
            return nil
        }
        return extractRunsText(renderer["text"])
    }

    private func extractRunsText(_ node: Any?) -> String? {
        guard let dict = node as? [String: Any],
              let runs = dict["runs"] as? [[String: Any]] else { return nil }
        return runs.compactMap { $0["text"] as? String }.joined()
    }

    private func extractBestThumbnail(_ node: Any?) -> String? {
        guard let dict = node as? [String: Any] else { return nil }
        if let renderer = dict["musicThumbnailRenderer"] as? [String: Any],
           let thumb = renderer["thumbnail"] as? [String: Any],
           let thumbs = thumb["thumbnails"] as? [[String: Any]] {
            return thumbs.last?["url"] as? String
        }
        if let thumbs = dict["thumbnails"] as? [[String: Any]] {
            return thumbs.last?["url"] as? String
        }
        return nil
    }
}
