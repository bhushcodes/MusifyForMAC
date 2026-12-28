import SwiftUI

public struct HomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let onOpenPlaylist: (Playlist) -> Void
    let onNavigate: (SidebarRoute) -> Void

    @State private var recentlyPlayed: [Track] = []
    @State private var favorites: [Track] = []
    @State private var recommendedTracks: [Track] = []
    @State private var isLoadingRecommended = false

    public init(onOpenPlaylist: @escaping (Playlist) -> Void, onNavigate: @escaping (SidebarRoute) -> Void) {
        self.onOpenPlaylist = onOpenPlaylist
        self.onNavigate = onNavigate
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Editorial Hero Grid
                HStack(alignment: .top, spacing: 16) {
                    NeoCard(backgroundColor: NeoColor.electricYellow, borderWidth: 1, shadowOffset: 6, padding: 22) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                NeoBadge("MUSIFY WORKSTATION", color: NeoColor.white)
                                if container.playback.offlineMode {
                                    NeoBadge("OFFLINE MODE", color: NeoColor.coral)
                                }
                            }
                            Text("Your desktop music studio.")
                                .font(NeoFont.display(28, weight: .bold))
                                .foregroundStyle(NeoColor.textPrimary(colorScheme))
                            Text("\(container.localLibraryService.localTracks.count) local tracks • \(container.playlistService.playlists.count) playlists • \(container.downloadManager.downloads.filter { $0.status == .completed }.count) offline")
                                .font(NeoFont.mono(12, weight: .semibold))
                                .foregroundStyle(NeoColor.textSecondary(colorScheme))
                            Spacer(minLength: 4)
                            HStack(spacing: 10) {
                                NeoButton("Search Music", icon: "magnifyingglass", color: NeoColor.white) {
                                    onNavigate(.search)
                                }
                                NeoButton("Live Radio", icon: "antenna.radiowaves.left.and.right", color: NeoColor.limeGreen) {
                                    onNavigate(.radio)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let featured = CuratedCatalog.featuredPlaylists.first {
                        NeoCard(backgroundColor: NeoColor.lavender, borderWidth: 1, shadowOffset: 6, padding: 18) {
                            VStack(alignment: .leading, spacing: 10) {
                                NeoBadge("FEATURED PICK", color: NeoColor.electricYellow)
                                HStack(spacing: 12) {
                                    NeoArtworkView(urlString: featured.artworkUrl, size: 72)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(featured.title)
                                            .font(NeoFont.heading(16, weight: .bold))
                                            .foregroundStyle(NeoColor.textPrimary(colorScheme))
                                            .lineLimit(2)
                                        Text("Curated Global Chart")
                                            .font(NeoFont.mono(11, weight: .medium))
                                            .foregroundStyle(NeoColor.textSecondary(colorScheme))
                                    }
                                }
                                Spacer(minLength: 4)
                                NeoButton("Open Playlist", icon: "play.fill", color: NeoColor.white) {
                                    onOpenPlaylist(featured)
                                }
                            }
                        }
                        .frame(width: 290)
                    }
                }

                // Quick Access
                HStack(spacing: 12) {
                    quickAccessTile("Favorites", icon: "heart.fill", color: NeoColor.coral) { onNavigate(.favorites) }
                    quickAccessTile("Playlists", icon: "music.note.list", color: NeoColor.limeGreen) { onNavigate(.playlists) }
                    quickAccessTile("Local Music", icon: "folder.fill", color: NeoColor.skyBlue) { onNavigate(.localMusic) }
                    quickAccessTile("Recap", icon: "chart.bar.fill", color: NeoColor.lavender) { onNavigate(.listeningRecap) }
                }

                // Featured Playlists
                sectionHeader("FEATURED PLAYLISTS", accent: NeoColor.limeGreen)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(CuratedCatalog.featuredPlaylists) { pl in
                            NeoPlaylistCard(title: pl.title, subtitle: "YouTube Playlist", artworkUrl: pl.artworkUrl, isPinned: pl.isPinned) {
                                onOpenPlaylist(pl)
                            }
                        }
                    }
                    .padding(.bottom, 6)
                }

                // Featured Albums
                sectionHeader("FEATURED ALBUMS", accent: NeoColor.lavender)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(CuratedCatalog.featuredAlbums) { album in
                            NeoAlbumCard(title: album.title, subtitle: "Album", artworkUrl: album.artworkUrl, accentColor: NeoColor.lavender) {
                                onOpenPlaylist(album)
                            }
                        }
                    }
                    .padding(.bottom, 6)
                }

                // Recently Played
                if !recentlyPlayed.isEmpty {
                    sectionHeader("RECENTLY PLAYED", accent: NeoColor.skyBlue)
                    VStack(spacing: 8) {
                        ForEach(recentlyPlayed.prefix(6)) { track in
                            NeoMusicCard(
                                track: track,
                                isPlaying: container.playback.currentTrack?.id == track.id,
                                isFavorite: container.playback.favoriteIds.contains(track.id),
                                onPlay: { container.playback.play(track: track, inQueue: recentlyPlayed) },
                                onToggleFavorite: { container.playback.toggleFavorite(track) },
                                onAddToQueue: { container.playback.addToQueue(track) }
                            )
                        }
                    }
                }

                // Recommended Tracks
                sectionHeader("RECOMMENDED FOR YOU", accent: NeoColor.coral)
                if isLoadingRecommended {
                    NeoLoadingView("Fetching recommendations...")
                        .frame(height: 120)
                } else if recommendedTracks.isEmpty {
                    NeoEmptyState(
                        icon: "sparkles",
                        title: "No Recommendations Yet",
                        message: container.playback.offlineMode ? "Disable Offline Mode to load online recommendations." : "Play a few tracks or search to personalize your feed.",
                        actionTitle: "Explore Search"
                    ) {
                        onNavigate(.search)
                    }
                    .frame(height: 220)
                } else {
                    VStack(spacing: 8) {
                        ForEach(recommendedTracks.prefix(10)) { track in
                            NeoMusicCard(
                                track: track,
                                isPlaying: container.playback.currentTrack?.id == track.id,
                                isFavorite: container.playback.favoriteIds.contains(track.id),
                                onPlay: { container.playback.play(track: track, inQueue: recommendedTracks) },
                                onToggleFavorite: { container.playback.toggleFavorite(track) },
                                onAddToQueue: { container.playback.addToQueue(track) }
                            )
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .task {
            await loadHomeData()
        }
    }

    private func quickAccessTile(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(NeoColor.black)
                    .frame(width: 34, height: 34)
                    .background(color)
                    .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 2))
                Text(title)
                    .font(NeoFont.heading(14, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                Spacer()
            }
            .padding(10)
            .neoSurface(borderWidth: 2, shadowOffset: 4)
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(_ title: String, accent: Color) -> some View {
        HStack(spacing: 8) {
            Rectangle().fill(accent).frame(width: 10, height: 22).overlay(Rectangle().stroke(NeoColor.black, lineWidth: 2))
            Text(title)
                .font(NeoFont.heading(18, weight: .bold))
                .foregroundStyle(NeoColor.textPrimary(colorScheme))
        }
    }

    private func loadHomeData() async {
        recentlyPlayed = (try? await container.trackRepo.fetchRecentlyPlayed(limit: 12)) ?? []
        favorites = (try? await container.trackRepo.fetchFavorites()) ?? []
        guard !container.playback.offlineMode else { return }
        if recommendedTracks.isEmpty {
            isLoadingRecommended = true
            defer { isLoadingRecommended = false }
            if let seedId = recentlyPlayed.first?.ytid ?? favorites.first?.ytid {
                recommendedTracks = (try? await container.youTubeProvider.fetchRelatedTracks(videoId: seedId)) ?? []
            } else if let firstPlaylist = CuratedCatalog.featuredPlaylists.first?.ytid {
                let res = try? await container.youTubeProvider.fetchPlaylistTracks(playlistId: firstPlaylist)
                recommendedTracks = res?.tracks ?? []
            }
        }
    }
}

public struct SearchView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let onOpenPlaylist: (Playlist) -> Void
    let onOpenArtist: (Artist) -> Void

    @State private var query = ""
    @State private var suggestions: [String] = []
    @State private var history: [String] = []
    @State private var results = SearchResultsBundle()
    @State private var matchingRadio: [RadioStation] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?
    @State private var suggestionTask: Task<Void, Never>?

    public init(onOpenPlaylist: @escaping (Playlist) -> Void, onOpenArtist: @escaping (Artist) -> Void) {
        self.onOpenPlaylist = onOpenPlaylist
        self.onOpenArtist = onOpenArtist
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("SEARCH")
                .font(NeoFont.display(26, weight: .bold))
                .foregroundStyle(NeoColor.textPrimary(colorScheme))

            HStack(spacing: 10) {
                NeoSearchField("Search songs, artists, albums, playlists, radio...", text: $query) {
                    executeSearch(query)
                }
                .onChange(of: query) { newValue in
                    scheduleSuggestions(for: newValue)
                    scheduleAutoSearch(for: newValue)
                }

                NeoButton("Search", icon: "magnifyingglass", color: NeoColor.electricYellow) {
                    executeSearch(query)
                }
                .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if !suggestions.isEmpty && !query.isEmpty && results.tracks.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestions.prefix(8), id: \.self) { sug in
                            NeoButton(sug, color: NeoColor.skyBlue) {
                                query = sug
                                executeSearch(sug)
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }
            }

            if isSearching {
                NeoLoadingView("Searching providers...")
            } else if let errorMessage {
                NeoErrorView(message: errorMessage) {
                    executeSearch(query)
                }
            } else if query.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("RECENT SEARCHES")
                            .font(NeoFont.technical(12, weight: .bold))
                        Spacer()
                        if !history.isEmpty {
                            NeoButton("Clear", color: NeoColor.coral) {
                                Task {
                                    try? await container.settingsRepo.clearSearchHistory()
                                    history = []
                                }
                            }
                        }
                    }
                    if history.isEmpty {
                        NeoEmptyState(icon: "magnifyingglass", title: "Search Anything", message: "Find tracks, artists, albums, playlists, and radio stations across all enabled providers.")
                    } else {
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(history, id: \.self) { item in
                                    HStack {
                                        Button {
                                            query = item
                                            executeSearch(item)
                                        } label: {
                                            HStack {
                                                Image(systemName: "clock")
                                                Text(item).font(NeoFont.body(14, weight: .semibold))
                                                Spacer()
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        Button {
                                            Task {
                                                try? await container.settingsRepo.removeSearchHistory(item)
                                                history.removeAll { $0 == item }
                                            }
                                        } label: {
                                            Image(systemName: "xmark")
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(10)
                                    .neoSurface(borderWidth: 2, shadowOffset: 2)
                                }
                            }
                        }
                    }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        if !matchingRadio.isEmpty {
                            Text("RADIO STATIONS").font(NeoFont.heading(16, weight: .bold))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(matchingRadio) { station in
                                        NeoAlbumCard(title: station.name, subtitle: station.genre, artworkUrl: station.imageUrl, badge: "RADIO", accentColor: NeoColor.coral) {
                                            container.playback.play(track: station.toTrack())
                                        }
                                    }
                                }
                            }
                        }

                        if !results.artists.isEmpty {
                            Text("ARTISTS").font(NeoFont.heading(16, weight: .bold))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(results.artists.prefix(5)) { artist in
                                        NeoArtistCard(name: artist.name, subtitle: artist.monthlyListeners, artworkUrl: artist.artworkUrl) {
                                            onOpenArtist(artist)
                                        }
                                    }
                                }
                            }
                        }

                        if !results.tracks.isEmpty {
                            Text("TRACKS").font(NeoFont.heading(16, weight: .bold))
                            VStack(spacing: 8) {
                                ForEach(results.tracks) { track in
                                    NeoMusicCard(
                                        track: track,
                                        isPlaying: container.playback.currentTrack?.id == track.id,
                                        isFavorite: container.playback.favoriteIds.contains(track.id),
                                        onPlay: { container.playback.play(track: track, inQueue: results.tracks) },
                                        onToggleFavorite: { container.playback.toggleFavorite(track) },
                                        onAddToQueue: { container.playback.addToQueue(track) }
                                    )
                                }
                            }
                        }

                        if !results.playlists.isEmpty {
                            Text("PLAYLISTS").font(NeoFont.heading(16, weight: .bold))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(results.playlists) { pl in
                                        NeoPlaylistCard(title: pl.title, subtitle: "Playlist", artworkUrl: pl.artworkUrl) {
                                            onOpenPlaylist(pl)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
        }
        .padding(24)
        .background(NeoColor.background(colorScheme))
        .task {
            history = (try? await container.settingsRepo.fetchSearchHistory()) ?? []
        }
    }

    private func scheduleSuggestions(for text: String) {
        suggestionTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !container.playback.offlineMode else {
            suggestions = []
            return
        }
        suggestionTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            if Task.isCancelled { return }
            if let list = try? await container.youTubeProvider.suggestions(query: trimmed) {
                suggestions = list
            }
        }
    }

    private func scheduleAutoSearch(for text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            searchTask?.cancel()
            results = SearchResultsBundle()
            matchingRadio = []
            isSearching = false
            return
        }
        guard trimmed.count >= 2 else { return }
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(500))
            if Task.isCancelled { return }
            executeSearch(trimmed)
        }
    }

    private func executeSearch(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        searchTask?.cancel()
        errorMessage = nil
        isSearching = true
        suggestions = []

        matchingRadio = container.radioService.stations.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed) || $0.genre.localizedCaseInsensitiveContains(trimmed)
        }

        searchTask = Task {
            try? await container.settingsRepo.addSearchHistory(trimmed)
            history = (try? await container.settingsRepo.fetchSearchHistory()) ?? []

            if container.playback.offlineMode {
                let localMatches = container.localLibraryService.localTracks.filter {
                    $0.title.localizedCaseInsensitiveContains(trimmed) || $0.artist.localizedCaseInsensitiveContains(trimmed)
                }
                results = SearchResultsBundle(tracks: localMatches)
                isSearching = false
                return
            }

            let bundle = await container.providerManager.searchAll(query: trimmed)
            if !Task.isCancelled {
                results = bundle
                isSearching = false
            }
        }
    }
}

public struct CatalogGridView: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let subtitle: String
    let items: [Playlist]
    let accentColor: Color
    let onOpenPlaylist: (Playlist) -> Void

    public init(title: String, subtitle: String, items: [Playlist], accentColor: Color, onOpenPlaylist: @escaping (Playlist) -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.items = items
        self.accentColor = accentColor
        self.onOpenPlaylist = onOpenPlaylist
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(NeoFont.display(26, weight: .bold))
                        .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    Text(subtitle)
                        .font(NeoFont.body(13, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 16)], spacing: 16) {
                    ForEach(items) { item in
                        NeoAlbumCard(title: item.title, subtitle: item.sourceType == .album ? "Album" : "Playlist", artworkUrl: item.artworkUrl, accentColor: accentColor) {
                            onOpenPlaylist(item)
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
    }
}
