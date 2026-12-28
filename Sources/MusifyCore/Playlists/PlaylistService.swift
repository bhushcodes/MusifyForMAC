import Foundation

@MainActor
public final class PlaylistService: ObservableObject {
    @Published public private(set) var playlists: [Playlist] = []
    @Published public private(set) var pinnedPlaylists: [Playlist] = []
    @Published public private(set) var folders: [PlaylistFolder] = []

    private let playlistRepo: PlaylistRepository
    private let trackRepo: TrackRepository

    public init(playlistRepo: PlaylistRepository, trackRepo: TrackRepository) {
        self.playlistRepo = playlistRepo
        self.trackRepo = trackRepo
    }

    public func refresh() async {
        do {
            playlists = try await playlistRepo.fetchAllPlaylists()
            pinnedPlaylists = try await playlistRepo.fetchPinnedPlaylists()
            folders = try await playlistRepo.fetchFolders()
        } catch {
            await AppLogger.shared.log("Failed to refresh playlists: \(error)", level: .error, category: "Playlists")
        }
    }

    public func createPlaylist(title: String, description: String? = nil, folderId: String? = nil, sourceType: PlaylistSourceType = .custom) async -> Playlist {
        let playlist = Playlist(title: title, description: description, sourceType: sourceType, folderId: folderId)
        try? await playlistRepo.savePlaylist(playlist)
        await refresh()
        return playlist
    }

    public func updatePlaylist(_ playlist: Playlist) async {
        var updated = playlist
        updated.updatedAt = Date()
        try? await playlistRepo.savePlaylist(updated)
        await refresh()
    }

    public func duplicatePlaylist(_ playlist: Playlist) async -> Playlist {
        let copy = Playlist(title: "\(playlist.title) (Copy)", description: playlist.description, artworkUrl: playlist.artworkUrl, sourceType: .custom, folderId: playlist.folderId)
        try? await playlistRepo.savePlaylist(copy)
        if let tracks = try? await playlistRepo.fetchTracks(playlistId: playlist.id) {
            try? await playlistRepo.replaceTracks(tracks, inPlaylist: copy.id)
        }
        await refresh()
        return copy
    }

    public func deletePlaylist(id: String) async {
        try? await playlistRepo.deletePlaylist(id: id)
        await refresh()
    }

    public func togglePin(_ playlist: Playlist) async {
        var updated = playlist
        updated.isPinned.toggle()
        updated.pinOrder = updated.isPinned ? pinnedPlaylists.count : nil
        await updatePlaylist(updated)
    }

    public func toggleLike(_ playlist: Playlist) async {
        var updated = playlist
        updated.isLiked.toggle()
        await updatePlaylist(updated)
    }

    public func createFolder(name: String) async {
        let folder = PlaylistFolder(name: name)
        try? await playlistRepo.saveFolder(folder)
        await refresh()
    }

    public func deleteFolder(id: String) async {
        try? await playlistRepo.deleteFolder(id: id)
        await refresh()
    }

    // MARK: - Share / Export / Import (Compatible base64url JSON)

    private struct SharedPlaylistPayload: Codable {
        let title: String
        let description: String?
        let tracks: [SharedTrack]

        struct SharedTrack: Codable {
            let ytid: String?
            let title: String
            let artist: String
        }
    }

    public func exportShareString(playlist: Playlist) async -> String? {
        guard let tracks = try? await playlistRepo.fetchTracks(playlistId: playlist.id) else { return nil }
        let payload = SharedPlaylistPayload(
            title: playlist.title,
            description: playlist.description,
            tracks: tracks.map { SharedPlaylistPayload.SharedTrack(ytid: $0.ytid, title: $0.title, artist: $0.artist) }
        )
        guard let data = try? JSONEncoder().encode(payload) else { return nil }
        let b64 = data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return "musify://playlist/\(b64)"
    }

    public func importShareString(_ shareString: String) async -> Playlist? {
        let clean = shareString.replacingOccurrences(of: "musify://playlist/", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        var b64 = clean.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64),
              let payload = try? JSONDecoder().decode(SharedPlaylistPayload.self, from: data) else {
            return nil
        }
        let playlist = await createPlaylist(title: payload.title, description: payload.description)
        let tracks = payload.tracks.compactMap { st -> Track? in
            guard let ytid = st.ytid else { return nil }
            return Track(id: "yt:\(ytid)", ytid: ytid, title: st.title, artist: st.artist, sourceType: .youtube)
        }
        try? await playlistRepo.replaceTracks(tracks, inPlaylist: playlist.id)
        await refresh()
        return playlist
    }
}
