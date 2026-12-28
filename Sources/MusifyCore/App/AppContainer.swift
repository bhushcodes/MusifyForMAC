import Foundation
import ServiceManagement

@MainActor
public final class AppContainer: ObservableObject {
    public let dbManager: DatabaseManager
    public let trackRepo: TrackRepository
    public let playlistRepo: PlaylistRepository
    public let settingsRepo: SettingsRepository
    public let radioRepo: RadioRepository

    public let equalizerService: EqualizerService
    public let outputDeviceManager: AudioOutputDeviceManager
    public let audioEngine: AudioEngine
    public let providerManager: ProviderManager
    public let youTubeProvider: YouTubeProvider
    public let youTubeMusicProvider: YouTubeMusicProvider
    public let sponsorBlockService: SponsorBlockService
    public let lyricsService: LyricsService
    public let downloadManager: DownloadManager
    public let localLibraryService: LocalLibraryService
    public let playlistService: PlaylistService
    public let spotifyImportService: SpotifyImportService
    public let radioService: RadioService
    public let statsService: ListeningStatsService
    public let nowPlayingService: NowPlayingService
    public let localSyncService: LocalSyncService
    public let playback: PlaybackCoordinator

    @Published public var themeMode: AppThemeMode = .system
    @Published public var launchAtLogin: Bool = false
    @Published public var showMiniPlayerWindow: Bool = false
    @Published public var showFullScreenPlayer: Bool = false
    @Published public var toastMessage: String?

    public init() throws {
        NeoFont.registerBundledFonts()

        let db = try DatabaseManager()
        self.dbManager = db
        self.trackRepo = TrackRepository(db: db.dbQueue)
        self.playlistRepo = PlaylistRepository(db: db.dbQueue)
        self.settingsRepo = SettingsRepository(db: db.dbQueue)
        self.radioRepo = RadioRepository(db: db.dbQueue)

        self.equalizerService = EqualizerService(db: db.dbQueue, settingsRepo: settingsRepo)
        self.outputDeviceManager = AudioOutputDeviceManager()
        self.audioEngine = AudioEngine(equalizerService: equalizerService)
        self.providerManager = ProviderManager(db: db.dbQueue)
        self.youTubeProvider = YouTubeProvider()
        self.youTubeMusicProvider = YouTubeMusicProvider()
        self.sponsorBlockService = SponsorBlockService()
        self.lyricsService = LyricsService(db: db.dbQueue)
        self.downloadManager = DownloadManager(db: db.dbQueue, providerManager: providerManager, sponsorBlock: sponsorBlockService)
        self.localLibraryService = LocalLibraryService(db: db.dbQueue, trackRepo: trackRepo)
        self.playlistService = PlaylistService(playlistRepo: playlistRepo, trackRepo: trackRepo)
        self.spotifyImportService = SpotifyImportService(ytMusicProvider: youTubeMusicProvider, playlistService: playlistService, playlistRepo: playlistRepo)
        self.radioService = RadioService(radioRepo: radioRepo)
        self.statsService = ListeningStatsService(db: db.dbQueue)
        self.nowPlayingService = NowPlayingService()
        self.localSyncService = LocalSyncService(db: db.dbQueue, settingsRepo: settingsRepo)

        self.playback = PlaybackCoordinator(
            audioEngine: audioEngine,
            providerManager: providerManager,
            downloadManager: downloadManager,
            trackRepo: trackRepo,
            playlistRepo: playlistRepo,
            settingsRepo: settingsRepo,
            sponsorBlock: sponsorBlockService,
            statsService: statsService,
            lyricsService: lyricsService,
            nowPlayingService: nowPlayingService
        )

        providerManager.register(youTubeProvider)
        providerManager.register(youTubeMusicProvider)
    }

    public func bootstrap() async {
        await providerManager.loadProviderStates()
        await equalizerService.loadPersistedState()
        await playback.restoreState()
        await localLibraryService.loadLocalLibrary()
        await playlistService.refresh()
        await downloadManager.loadDownloads()
        await radioService.loadStations()
        await statsService.refresh()
        await localSyncService.loadState()

        if let savedTheme: String = try? await settingsRepo.get("themeMode", default: AppThemeMode.system.rawValue),
           let mode = AppThemeMode(rawValue: savedTheme) {
            themeMode = mode
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    public func setThemeMode(_ mode: AppThemeMode) {
        themeMode = mode
        Task { try? await settingsRepo.set("themeMode", value: mode.rawValue) }
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
        } catch {
            showToast("Launch at login requires a signed .app bundle")
        }
    }

    public func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(3))
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }
}
