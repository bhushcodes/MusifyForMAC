import SwiftUI
import UniformTypeIdentifiers

public struct TrackListPageView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let title: String
    let subtitle: String
    let tracks: [Track]
    let accentColor: Color
    let emptyMessage: String
    let clearAction: (() -> Void)?

    @State private var filterText = ""

    public init(
        title: String,
        subtitle: String,
        tracks: [Track],
        accentColor: Color = NeoColor.electricYellow,
        emptyMessage: String = "No tracks found.",
        clearAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.tracks = tracks
        self.accentColor = accentColor
        self.emptyMessage = emptyMessage
        self.clearAction = clearAction
    }

    private var filtered: [Track] {
        guard !filterText.isEmpty else { return tracks }
        return tracks.filter {
            $0.title.localizedCaseInsensitiveContains(filterText) ||
            $0.artist.localizedCaseInsensitiveContains(filterText)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(NeoFont.display(26, weight: .bold))
                        .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    Text("\(tracks.count) tracks • \(subtitle)")
                        .font(NeoFont.mono(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                Spacer()
                if !tracks.isEmpty {
                    NeoButton("Play All", icon: "play.fill", color: accentColor) {
                        container.playback.playAll(filtered, shuffled: false)
                    }
                    NeoButton("Shuffle", icon: "shuffle", color: NeoColor.white) {
                        container.playback.playAll(filtered, shuffled: true)
                    }
                }
                if let clearAction, !tracks.isEmpty {
                    NeoButton("Clear", icon: "trash", color: NeoColor.coral, action: clearAction)
                }
            }

            if !tracks.isEmpty {
                NeoSearchField("Filter tracks...", text: $filterText)
            }

            if filtered.isEmpty {
                NeoEmptyState(icon: "music.note", title: title, message: emptyMessage)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filtered) { track in
                            NeoMusicCard(
                                track: track,
                                isPlaying: container.playback.currentTrack?.id == track.id,
                                isFavorite: container.playback.favoriteIds.contains(track.id),
                                onPlay: { container.playback.play(track: track, inQueue: filtered) },
                                onToggleFavorite: { container.playback.toggleFavorite(track) },
                                onAddToQueue: { container.playback.addToQueue(track) }
                            )
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
        }
        .padding(24)
        .background(NeoColor.background(colorScheme))
    }
}

public struct PlaylistsGridView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let onOpenPlaylist: (Playlist) -> Void
    let onOpenSpotifyImport: () -> Void

    @State private var showCreateSheet = false
    @State private var newTitle = ""
    @State private var newFolderName = ""
    @State private var showFolderSheet = false
    @State private var shareImportText = ""
    @State private var showImportShareSheet = false

    public init(onOpenPlaylist: @escaping (Playlist) -> Void, onOpenSpotifyImport: @escaping () -> Void) {
        self.onOpenPlaylist = onOpenPlaylist
        self.onOpenSpotifyImport = onOpenSpotifyImport
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("PLAYLISTS")
                        .font(NeoFont.display(26, weight: .bold))
                    Spacer()
                    NeoButton("New Playlist", icon: "plus", color: NeoColor.electricYellow) {
                        showCreateSheet = true
                    }
                    NeoButton("New Folder", icon: "folder.badge.plus", color: NeoColor.skyBlue) {
                        showFolderSheet = true
                    }
                    NeoButton("Sync Spotify / Apple Music", icon: "arrow.triangle.2.circlepath", color: NeoColor.limeGreen, action: onOpenSpotifyImport)
                    if container.playlistService.playlists.contains(where: { $0.externalSyncUrl != nil }) {
                        NeoButton("Sync All", icon: "arrow.clockwise", color: NeoColor.coral) {
                            Task {
                                let count = await container.spotifyImportService.syncAllExternalPlaylists()
                                container.showToast("Synced \(count) playlist(s)")
                            }
                        }
                    }
                    NeoButton("Import Link", icon: "link", color: NeoColor.lavender) {
                        showImportShareSheet = true
                    }
                }

                if !container.playlistService.pinnedPlaylists.isEmpty {
                    Text("PINNED")
                        .font(NeoFont.technical(12, weight: .bold))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(container.playlistService.pinnedPlaylists) { pl in
                                NeoPlaylistCard(title: pl.title, subtitle: pl.sourceType.rawValue.capitalized, artworkUrl: pl.artworkUrl, isPinned: true) {
                                    onOpenPlaylist(pl)
                                }
                            }
                        }
                    }
                }

                if !container.playlistService.folders.isEmpty {
                    Text("FOLDERS")
                        .font(NeoFont.technical(12, weight: .bold))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
                        ForEach(container.playlistService.folders) { folder in
                            NeoCard(backgroundColor: NeoColor.skyBlue.opacity(0.35), borderWidth: 2, shadowOffset: 4, padding: 12) {
                                HStack {
                                    Image(systemName: "folder.fill")
                                    Text(folder.name).font(NeoFont.heading(14, weight: .bold))
                                    Spacer()
                                    Button {
                                        Task { await container.playlistService.deleteFolder(id: folder.id) }
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }

                Text("ALL PLAYLISTS")
                    .font(NeoFont.technical(12, weight: .bold))
                if container.playlistService.playlists.isEmpty {
                    NeoEmptyState(icon: "music.note.list", title: "No Playlists Yet", message: "Create a playlist or import one from Spotify CSV.", actionTitle: "Create Playlist") {
                        showCreateSheet = true
                    }
                    .frame(height: 240)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 16)], spacing: 16) {
                        ForEach(container.playlistService.playlists) { pl in
                            NeoPlaylistCard(title: pl.title, subtitle: pl.sourceType.rawValue.capitalized, artworkUrl: pl.artworkUrl, isPinned: pl.isPinned) {
                                onOpenPlaylist(pl)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .sheet(isPresented: $showCreateSheet) {
            NeoDialog(title: "Create Playlist", onClose: { showCreateSheet = false }) {
                VStack(alignment: .leading, spacing: 12) {
                    NeoTextField("Playlist name", text: $newTitle)
                    HStack {
                        Spacer()
                        NeoButton("Create", color: NeoColor.limeGreen) {
                            let title = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !title.isEmpty else { return }
                            Task {
                                _ = await container.playlistService.createPlaylist(title: title)
                                newTitle = ""
                                showCreateSheet = false
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .sheet(isPresented: $showFolderSheet) {
            NeoDialog(title: "New Folder", onClose: { showFolderSheet = false }) {
                VStack(alignment: .leading, spacing: 12) {
                    NeoTextField("Folder name", text: $newFolderName)
                    HStack {
                        Spacer()
                        NeoButton("Create", color: NeoColor.skyBlue) {
                            let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty else { return }
                            Task {
                                await container.playlistService.createFolder(name: name)
                                newFolderName = ""
                                showFolderSheet = false
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .sheet(isPresented: $showImportShareSheet) {
            NeoDialog(title: "Import Shared Playlist Link", onClose: { showImportShareSheet = false }) {
                VStack(alignment: .leading, spacing: 12) {
                    NeoTextField("Paste musify://playlist/... link", text: $shareImportText)
                    HStack {
                        Spacer()
                        NeoButton("Import", color: NeoColor.limeGreen) {
                            Task {
                                if let pl = await container.playlistService.importShareString(shareImportText) {
                                    container.showToast("Imported \(pl.title)")
                                    shareImportText = ""
                                    showImportShareSheet = false
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

public struct PlaylistDetailView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let playlist: Playlist
    @State private var tracks: [Track] = []
    @State private var sortOption: PlaylistSortOption = .default
    @State private var filterText = ""
    @State private var isLoading = false

    public init(playlist: Playlist) {
        self.playlist = playlist
    }

    private var filteredTracks: [Track] {
        guard !filterText.isEmpty else { return tracks }
        return tracks.filter {
            $0.title.localizedCaseInsensitiveContains(filterText) ||
            $0.artist.localizedCaseInsensitiveContains(filterText)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 18) {
                NeoArtworkView(urlString: playlist.artworkUrl, fallbackIcon: "music.note.list", accentColor: NeoColor.limeGreen, size: 112)
                VStack(alignment: .leading, spacing: 8) {
                    Text(playlist.sourceType.rawValue.uppercased())
                        .font(NeoFont.technical(11, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(NeoColor.electricYellow)
                        .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                    Text(playlist.title)
                        .font(NeoFont.display(26, weight: .bold))
                    Text("\(tracks.count) tracks")
                        .font(NeoFont.mono(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))

                    HStack(spacing: 10) {
                        NeoButton("Play", icon: "play.fill", color: NeoColor.electricYellow) {
                            container.playback.playAll(filteredTracks)
                        }
                        NeoButton("Shuffle", icon: "shuffle", color: NeoColor.white) {
                            container.playback.playAll(filteredTracks, shuffled: true)
                        }
                        NeoButton("Download All", icon: "arrow.down.circle", color: NeoColor.limeGreen) {
                            for track in tracks {
                                container.downloadManager.downloadTrack(track, quality: container.playback.audioQuality)
                            }
                            container.showToast("Queued \(tracks.count) tracks for download")
                        }
                        NeoButton("Pin", icon: playlist.isPinned ? "pin.fill" : "pin", color: NeoColor.skyBlue) {
                            Task { await container.playlistService.togglePin(playlist) }
                        }
                        if playlist.externalSyncUrl != nil {
                            NeoButton("Sync", icon: "arrow.triangle.2.circlepath", color: NeoColor.coral) {
                                Task {
                                    if let rep = try? await container.spotifyImportService.syncPlaylist(playlist) {
                                        await reloadLocalTracks()
                                        container.showToast("Synced \(rep.matchedCount) tracks")
                                    }
                                }
                            }
                        }
                        NeoButton("Share", icon: "square.and.arrow.up", color: NeoColor.lavender) {
                            Task {
                                if let link = await container.playlistService.exportShareString(playlist: playlist) {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(link, forType: .string)
                                    container.showToast("Copied playlist share link")
                                }
                            }
                        }
                    }
                }
                Spacer()
            }

            HStack {
                NeoSearchField("Filter playlist...", text: $filterText)
                NeoSegmentedControl(
                    options: PlaylistSortOption.allCases.map { ($0, $0.displayName) },
                    selection: $sortOption
                )
                .onChange(of: sortOption) { _ in
                    Task { await reloadLocalTracks() }
                }
            }

            if isLoading {
                NeoLoadingView("Loading playlist tracks...")
            } else if filteredTracks.isEmpty {
                NeoEmptyState(icon: "music.note", title: "Empty Playlist", message: "Add tracks from Search or Local Music.")
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredTracks) { track in
                            NeoMusicCard(
                                track: track,
                                isPlaying: container.playback.currentTrack?.id == track.id,
                                isFavorite: container.playback.favoriteIds.contains(track.id),
                                onPlay: { container.playback.play(track: track, inQueue: filteredTracks) },
                                onToggleFavorite: { container.playback.toggleFavorite(track) },
                                onAddToQueue: { container.playback.addToQueue(track) }
                            )
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
        }
        .padding(24)
        .background(NeoColor.background(colorScheme))
        .task(id: playlist.id) {
            await loadPlaylist()
        }
    }

    private func reloadLocalTracks() async {
        tracks = (try? await container.playlistRepo.fetchTracks(playlistId: playlist.id, sort: sortOption)) ?? []
    }

    private func loadPlaylist() async {
        await reloadLocalTracks()
        if tracks.isEmpty, let ytid = playlist.ytid, !container.playback.offlineMode {
            isLoading = true
            defer { isLoading = false }
            if let res = try? await container.youTubeProvider.fetchPlaylistTracks(playlistId: ytid) {
                tracks = res.tracks
                try? await container.playlistRepo.savePlaylist(playlist)
                try? await container.playlistRepo.replaceTracks(res.tracks, inPlaylist: playlist.id)
            }
        }
    }
}

public struct ArtistDetailView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let artist: Artist
    @State private var profile: ArtistProfile?
    @State private var isLoading = false

    public init(artist: Artist) {
        self.artist = artist
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 18) {
                    NeoArtworkView(urlString: profile?.artist.artworkUrl ?? artist.artworkUrl, fallbackIcon: "person.fill", accentColor: NeoColor.coral, size: 112)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ARTIST")
                            .font(NeoFont.technical(11, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(NeoColor.coral)
                            .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                        Text(profile?.artist.name ?? artist.name)
                            .font(NeoFont.display(28, weight: .bold))
                        if let listeners = profile?.artist.monthlyListeners ?? artist.monthlyListeners {
                            Text(listeners)
                                .font(NeoFont.mono(12, weight: .medium))
                                .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        }
                        if let songs = profile?.topSongs, !songs.isEmpty {
                            HStack(spacing: 10) {
                                NeoButton("Play Top Songs", icon: "play.fill", color: NeoColor.electricYellow) {
                                    container.playback.playAll(songs)
                                }
                                NeoButton("Shuffle", icon: "shuffle", color: NeoColor.white) {
                                    container.playback.playAll(songs, shuffled: true)
                                }
                            }
                        }
                    }
                    Spacer()
                }

                if isLoading {
                    NeoLoadingView("Loading artist catalog...")
                        .frame(height: 200)
                } else if let profile {
                    if !profile.topSongs.isEmpty {
                        Text("TOP SONGS").font(NeoFont.heading(16, weight: .bold))
                        VStack(spacing: 8) {
                            ForEach(profile.topSongs) { track in
                                NeoMusicCard(
                                    track: track,
                                    isPlaying: container.playback.currentTrack?.id == track.id,
                                    isFavorite: container.playback.favoriteIds.contains(track.id),
                                    onPlay: { container.playback.play(track: track, inQueue: profile.topSongs) },
                                    onToggleFavorite: { container.playback.toggleFavorite(track) },
                                    onAddToQueue: { container.playback.addToQueue(track) }
                                )
                            }
                        }
                    }

                    if !profile.albums.isEmpty {
                        Text("ALBUMS").font(NeoFont.heading(16, weight: .bold))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(profile.albums) { album in
                                    NeoAlbumCard(title: album.title, subtitle: album.year ?? "Album", artworkUrl: album.artworkUrl) {}
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .task(id: artist.channelId) {
            isLoading = true
            profile = try? await container.youTubeMusicProvider.fetchArtistProfile(channelId: artist.channelId)
            isLoading = false
        }
    }
}

public struct LocalMusicView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    @State private var filterText = ""

    public init() {}

    private var filtered: [Track] {
        let all = container.localLibraryService.localTracks
        guard !filterText.isEmpty else { return all }
        return all.filter {
            $0.title.localizedCaseInsensitiveContains(filterText) ||
            $0.artist.localizedCaseInsensitiveContains(filterText)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("LOCAL MUSIC")
                        .font(NeoFont.display(26, weight: .bold))
                    Text("\(container.localLibraryService.localTracks.count) tracks • MP3, FLAC, WAV, AAC, M4A, ALAC, AIFF")
                        .font(NeoFont.mono(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                Spacer()
                NeoButton("Import Files", icon: "doc.badge.plus", color: NeoColor.electricYellow) {
                    pickAudioFiles()
                }
                NeoButton("Add Folder", icon: "folder.badge.plus", color: NeoColor.limeGreen) {
                    pickFolder()
                }
                NeoButton("Rescan", icon: "arrow.clockwise", color: NeoColor.skyBlue) {
                    Task { await container.localLibraryService.rescanMonitoredFolders() }
                }
            }

            if !container.localLibraryService.monitoredFolders.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(container.localLibraryService.monitoredFolders) { folder in
                            HStack(spacing: 6) {
                                Image(systemName: "folder.fill")
                                Text(URL(fileURLWithPath: folder.path).lastPathComponent)
                                    .font(NeoFont.mono(11, weight: .bold))
                                Button {
                                    Task { await container.localLibraryService.removeMonitoredFolder(folder) }
                                } label: {
                                    Image(systemName: "xmark")
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .neoSurface(borderWidth: 2, shadowOffset: 2, background: NeoColor.skyBlue.opacity(0.4))
                        }
                    }
                }
            }

            NeoSearchField("Filter local tracks...", text: $filterText)

            if container.localLibraryService.isScanning {
                NeoLoadingView("Scanning audio metadata...")
            } else if filtered.isEmpty {
                NeoEmptyState(
                    icon: "folder.fill",
                    title: "No Local Music Yet",
                    message: "Drop audio files here, or click Import Files / Add Folder.",
                    actionTitle: "Import Files"
                ) {
                    pickAudioFiles()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filtered) { track in
                            NeoMusicCard(
                                track: track,
                                isPlaying: container.playback.currentTrack?.id == track.id,
                                isFavorite: container.playback.favoriteIds.contains(track.id),
                                onPlay: { container.playback.play(track: track, inQueue: filtered) },
                                onToggleFavorite: { container.playback.toggleFavorite(track) },
                                onAddToQueue: { container.playback.addToQueue(track) }
                            )
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
        }
        .padding(24)
        .background(NeoColor.background(colorScheme))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            for provider in providers {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url {
                        Task { @MainActor in
                            _ = await container.localLibraryService.importFiles([url])
                        }
                    }
                }
            }
            return true
        }
    }

    private func pickAudioFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK {
            Task {
                let count = await container.localLibraryService.importFiles(panel.urls)
                container.showToast("Imported \(count) local track(s)")
            }
        }
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url {
            Task {
                await container.localLibraryService.addMonitoredFolder(url)
                container.showToast("Added folder \(url.lastPathComponent)")
            }
        }
    }
}
