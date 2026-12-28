import SwiftUI

public struct MainShellView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    @State private var selectedRoute: SidebarRoute = .home
    @State private var detailDestination: DetailDestination?
    @State private var showLyricsPanel = false
    @State private var showQueuePanel = false
    @State private var showEqualizerPanel = false
    @State private var favorites: [Track] = []
    @State private var recents: [Track] = []
    @State private var mostPlayed: [Track] = []

    public init() {}

    public var body: some View {
        ZStack {
            NeoGlassBackdrop()

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    // Left Neobrutalist Sidebar
                    NeoSidebar {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 18) {
                                HStack(spacing: 10) {
                                    Image(systemName: "waveform")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(colorScheme == .dark ? NeoColor.white : NeoColor.black)
                                        .frame(width: 34, height: 34)
                                        .background(Circle().fill(NeoColor.electricYellow.opacity(0.5)))
                                        .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 1))
                                    Text("MusifyForMAC")
                                        .font(NeoFont.display(18, weight: .bold))
                                }
                                .padding(.bottom, 4)

                                sidebarSection("DISCOVER", routes: SidebarRoute.discoverRoutes, accent: NeoColor.electricYellow)
                                sidebarSection("YOUR MUSIC", routes: SidebarRoute.yourMusicRoutes, accent: NeoColor.limeGreen)
                                sidebarSection("OTHER", routes: SidebarRoute.otherRoutes, accent: NeoColor.skyBlue)
                                sidebarSection("SYSTEM", routes: SidebarRoute.bottomRoutes, accent: NeoColor.lavender)
                            }
                            .padding(14)
                        }
                        .frame(width: 224)
                    }

                    // Main Content Workspace
                    VStack(spacing: 0) {
                        if let detailDestination {
                            HStack {
                                NeoButton("Back", icon: "chevron.left", color: NeoColor.white) {
                                    self.detailDestination = nil
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 24)
                            .padding(.top, 14)

                            detailContent(detailDestination)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            mainContent(for: selectedRoute)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .background(NeoColor.background(colorScheme))

                    // Optional Side Panel (Lyrics / Queue / EQ)
                    if showLyricsPanel {
                        LyricsView(playback: container.playback, audioEngine: container.audioEngine)
                            .frame(width: 340)
                            .overlay(Rectangle().frame(width: 3).foregroundStyle(NeoColor.border(colorScheme)), alignment: .leading)
                    } else if showQueuePanel {
                        QueueSheetView(playback: container.playback)
                            .frame(width: 320)
                            .overlay(Rectangle().frame(width: 3).foregroundStyle(NeoColor.border(colorScheme)), alignment: .leading)
                    } else if showEqualizerPanel {
                        EqualizerView(eq: container.equalizerService)
                            .frame(width: 400)
                            .overlay(Rectangle().frame(width: 3).foregroundStyle(NeoColor.border(colorScheme)), alignment: .leading)
                    }
                }

                PersistentPlayerBar(
                    playback: container.playback,
                    audioEngine: container.audioEngine,
                    outputManager: container.outputDeviceManager,
                    showLyricsSheet: Binding(
                        get: { showLyricsPanel },
                        set: { val in
                            showLyricsPanel = val
                            if val { showQueuePanel = false; showEqualizerPanel = false }
                        }
                    ),
                    showQueueSheet: Binding(
                        get: { showQueuePanel },
                        set: { val in
                            showQueuePanel = val
                            if val { showLyricsPanel = false; showEqualizerPanel = false }
                        }
                    ),
                    showEqualizerSheet: Binding(
                        get: { showEqualizerPanel },
                        set: { val in
                            showEqualizerPanel = val
                            if val { showLyricsPanel = false; showQueuePanel = false }
                        }
                    )
                )
            }

            // Full-screen player overlay
            if container.showFullScreenPlayer {
                FullScreenPlayerView(playback: container.playback, audioEngine: container.audioEngine)
                    .transition(.opacity)
            }

            // Toast Notification
            if let toast = container.toastMessage {
                VStack {
                    HStack {
                        Spacer()
                        NeoNotification(message: toast, kind: .success) {
                            container.toastMessage = nil
                        }
                        .frame(maxWidth: 360)
                    }
                    .padding(20)
                    Spacer()
                }
            }
        }
        .preferredColorScheme(preferredScheme)
        .onChange(of: selectedRoute) { _ in
            detailDestination = nil
            Task { await refreshRouteData() }
        }
        .onChange(of: container.playback.lastErrorMessage) { msg in
            if let msg {
                container.showToast(msg)
            }
        }
        .task {
            await refreshRouteData()
        }
    }

    private var preferredScheme: ColorScheme? {
        switch container.themeMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    private func sidebarSection(_ title: String, routes: [SidebarRoute], accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(NeoFont.technical(10, weight: .bold))
                .foregroundStyle(NeoColor.textSecondary(colorScheme))
                .padding(.horizontal, 6)
            ForEach(routes) { route in
                NeoSidebarItem(
                    title: route.title,
                    icon: route.icon,
                    isSelected: selectedRoute == route && detailDestination == nil,
                    accentColor: accent
                ) {
                    selectedRoute = route
                    detailDestination = nil
                }
            }
        }
    }

    @ViewBuilder
    private func mainContent(for route: SidebarRoute) -> some View {
        switch route {
        case .home:
            HomeView(
                onOpenPlaylist: { detailDestination = .playlist($0) },
                onNavigate: { selectedRoute = $0 }
            )
        case .explore:
            CatalogGridView(
                title: "EXPLORE",
                subtitle: "Curated playlists and albums",
                items: CuratedCatalog.featuredPlaylists + CuratedCatalog.featuredAlbums,
                accentColor: NeoColor.skyBlue
            ) { detailDestination = .playlist($0) }
        case .search:
            SearchView(
                onOpenPlaylist: { detailDestination = .playlist($0) },
                onOpenArtist: { detailDestination = .artist($0) }
            )
        case .trending:
            CatalogGridView(
                title: "TRENDING",
                subtitle: "Popular global charts and playlists",
                items: CuratedCatalog.featuredPlaylists,
                accentColor: NeoColor.coral
            ) { detailDestination = .playlist($0) }
        case .newReleases:
            CatalogGridView(
                title: "NEW RELEASES",
                subtitle: "Featured albums and fresh drops",
                items: CuratedCatalog.featuredAlbums,
                accentColor: NeoColor.lavender
            ) { detailDestination = .playlist($0) }
        case .library:
            PlaylistsGridView(
                onOpenPlaylist: { detailDestination = .playlist($0) },
                onOpenSpotifyImport: { detailDestination = .spotifyImport }
            )
        case .favorites:
            TrackListPageView(
                title: "FAVORITES",
                subtitle: "Your liked songs",
                tracks: favorites,
                accentColor: NeoColor.coral,
                emptyMessage: "Heart any track to save it to Favorites."
            )
        case .playlists:
            PlaylistsGridView(
                onOpenPlaylist: { detailDestination = .playlist($0) },
                onOpenSpotifyImport: { detailDestination = .spotifyImport }
            )
        case .albums:
            CatalogGridView(
                title: "ALBUMS",
                subtitle: "Featured and saved albums",
                items: CuratedCatalog.featuredAlbums + container.playlistService.playlists.filter { $0.sourceType == .album },
                accentColor: NeoColor.lavender
            ) { detailDestination = .playlist($0) }
        case .artists:
            NeoEmptyState(icon: "person.2.fill", title: "Artists", message: "Search for any artist in Search to view their full discography, top songs, and related artists.", actionTitle: "Go to Search") {
                selectedRoute = .search
            }
        case .downloads:
            DownloadsView()
        case .localMusic:
            LocalMusicView()
        case .radio:
            RadioView()
        case .listeningRecap:
            ListeningRecapView(stats: container.statsService)
        case .recentlyPlayed:
            TrackListPageView(
                title: "RECENTLY PLAYED",
                subtitle: "Your listening timeline",
                tracks: recents,
                accentColor: NeoColor.skyBlue,
                emptyMessage: "Tracks you play will appear here."
            )
        case .mostPlayed:
            TrackListPageView(
                title: "MOST PLAYED",
                subtitle: "Ranked by qualified plays",
                tracks: mostPlayed,
                accentColor: NeoColor.electricYellow,
                emptyMessage: "Play tracks for 30+ seconds to build your Most Played list."
            )
        case .settings:
            SettingsView { detailDestination = $0 }
        case .about:
            AboutView()
        }
    }

    @ViewBuilder
    private func detailContent(_ dest: DetailDestination) -> some View {
        switch dest {
        case .playlist(let pl):
            PlaylistDetailView(playlist: pl)
        case .artist(let artist):
            ArtistDetailView(artist: artist)
        case .spotifyImport:
            SpotifyImportView()
        case .localSync:
            LocalSyncView(sync: container.localSyncService)
        case .equalizer:
            EqualizerView(eq: container.equalizerService)
        }
    }

    private func refreshRouteData() async {
        favorites = (try? await container.trackRepo.fetchFavorites()) ?? []
        recents = (try? await container.trackRepo.fetchRecentlyPlayed(limit: 100)) ?? []
        mostPlayed = ((try? await container.trackRepo.fetchMostPlayed(limit: 50)) ?? []).map(\.track)
    }
}
