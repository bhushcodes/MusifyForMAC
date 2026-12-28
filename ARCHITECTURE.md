# Architecture — Musify for macOS

## 1. Architectural Overview

Musify for macOS is built using **MVVM + Modular Services & Repositories** in **Swift 6** with strict concurrency (`@MainActor` for UI/ViewModels, `actor` for shared services, database, audio engine, and download state).

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              SwiftUI + AppKit                           │
│  MainWindow (NavigationSplitView) │ MiniPlayerWindow │ MenuBarPopover   │
│  FullScreenPlayerView             │ Neobrutalism DesignSystem           │
└───────────────────────────────────┬─────────────────────────────────────┘
                                    │ @Observable ViewModels (@MainActor)
┌───────────────────────────────────▼─────────────────────────────────────┐
│                          Domain & Feature Services                      │
│  PlaybackCoordinator  │ ProviderManager     │ LibraryService            │
│  PlaylistService      │ DownloadManager     │ LyricsService             │
│  EqualizerService     │ RadioService        │ StatisticsService         │
│  SponsorBlockService  │ LocalSyncService    │ NowPlayingService         │
└───────────┬───────────────────────┬───────────────────────┬─────────────┘
            │                       │                       │
┌───────────▼───────────┐ ┌─────────▼─────────┐ ┌───────────▼─────────────┐
│     AudioEngine       │ │  MusicProviders   │ │   Persistence (GRDB)    │
│ AVAudioEngine (EQ/DSP)│ │ YouTube / YTMusic │ │ SQLite WAL + Migrations │
│ AVPlayer (Stream/HLS) │ │ Radio / Local     │ │ FTS / Indexes / Backup  │
└───────────────────────┘ └───────────────────┘ └─────────────────────────┘
```

---

## 2. Module Structure

```
Musify/
├── Package.swift / Musify.xcodeproj
├── Sources/
│   ├── App/                    # App entry point, AppDelegate, MenuBar, Window management, DI Container
│   ├── Core/                   # Shared utilities, Logger, Errors, Extensions, Formatters
│   ├── DesignSystem/           # Neobrutalism tokens, colors, typography, 25+ Neo* components
│   ├── Models/                 # Track, Artist, Album, Playlist, RadioStation, Lyrics, Stats, Settings
│   ├── Database/               # GRDB DatabaseManager, Migrations, SQLite schema
│   ├── Repositories/           # TrackRepository, PlaylistRepository, StatsRepository, SettingsRepository
│   ├── Networking/             # HTTPClient, ProxyService, ImageCache
│   ├── MusicSources/           # MusicProvider protocol, ProviderManager, YouTube, YouTubeMusic, CuratedDB
│   ├── AudioEngine/            # AudioEngine, AVAudioEngine EQ pipeline, AVPlayer stream handler, OutputDevice
│   ├── Playback/               # PlaybackCoordinator, QueueManager, SleepTimer, SponsorBlockService
│   ├── Search/                 # SearchService, SearchHistory, Suggestions
│   ├── Discovery/              # DiscoveryService (Home, Trending, New Releases, Recommendations)
│   ├── Library/                # LocalLibraryService, FolderMonitor, MetadataExtractor, SecurityBookmarks
│   ├── Playlists/              # PlaylistService, SmartPlaylistEngine, SpotifyImportService, PlaylistSharing
│   ├── Downloads/              # DownloadManager, OfflineStorageService
│   ├── Lyrics/                 # LyricsService, LRCParser, LRCLibProvider, FallbackProviders
│   ├── Equalizer/              # EqualizerService, EqualizerPresets
│   ├── Radio/                  # RadioService, RadioBrowserClient, CuratedStations
│   ├── Statistics/             # ListeningStatsService, TimeMachineEngine, WrappedEngine
│   ├── Synchronization/        # LocalSyncService, DiscoveryUDP, SRP6aPairing, CryptoAESGCM, CRDTMerge
│   ├── Settings/               # SettingsService, BackupRestoreService, UpdateService
│   ├── macOSIntegration/       # NowPlayingService, MediaKeys, Notifications, LaunchAtLogin, MiniPlayer
│   └── Views/                  # All SwiftUI screens & view models
└── Tests/                      # XCTest unit, integration, and reliability suites
```

---

## 3. Audio Pipeline Design

To support **both** real-time 10-band EQ (`AVAudioUnitEQ`) on local/downloaded files **and** reliable streaming for remote YouTube/Radio HTTP/HLS URLs:

1. **Local & Downloaded Audio Files** (`file://`):
   - Played through `AVAudioEngine` -> `AVAudioPlayerNode` -> `AVAudioUnitEQ` (10 bands) -> `AVAudioUnitTimePitch` (playback rate) -> `mainMixerNode` -> `outputNode`.
   - Provides sample-accurate seeking, real-time EQ gain updates, and gapless scheduling via `scheduleSegment` / `scheduleFile`.
2. **Remote HTTP / HLS Streams** (`https://`):
   - Played through `AVPlayer` with custom HTTP headers (`AVURLAssetHTTPHeaderFieldsKey` for Innertube `User-Agent` and client headers) and `MTAudioProcessingTap` (or `AVAudioEngine` bridge where applicable) + `AVPlayerLooper` / `AVQueuePlayer` for next-item preloading.
   - `AVAudioOutputDevice` selection via `AudioObjectSetPropertyData` (`kAudioHardwarePropertyDefaultOutputDevice` / `AVAudioEngine.outputNode.auAudioUnit.setDeviceID`).

---

## 4. Database Schema (SQLite + GRDB.swift)

WAL-mode SQLite database stored in `~/Library/Application Support/Musify/musify.sqlite`:

- `tracks`: `id`, `ytid`, `title`, `artist`, `album`, `albumArtist`, `durationMs`, `artworkUrl`, `localPath`, `sourceType`, `format`, `bitrate`, `year`, `genre`, `trackNumber`, `dateAdded`
- `artists`: `id`, `channelId`, `name`, `artworkUrl`, `monthlyListeners`, `isLiked`
- `albums`: `id`, `browseId`, `title`, `artist`, `artworkUrl`, `year`, `isLiked`
- `playlists`: `id`, `ytid`, `title`, `description`, `artworkPath`, `sourceType` (`custom`, `youtube`, `album`, `smart`), `folderId`, `isLiked`, `isPinned`, `pinOrder`, `sortOrder`, `createdAt`, `updatedAt`
- `playlist_tracks`: `playlistId`, `trackId`, `position`, `addedAt` (composite PK + FKs with `ON DELETE CASCADE`)
- `playlist_folders`: `id`, `name`, `createdAt`
- `favorites`: `trackId`, `addedAt`
- `listening_history`: `id`, `trackId`, `playedAt`, `durationListenedMs`, `qualifiedPlay`
- `playback_queue`: `position`, `trackId`, `isCurrent`
- `downloads`: `trackId`, `localFilePath`, `artworkLocalPath`, `sponsorSegmentsJson`, `status`, `progress`, `fileSizeBytes`, `downloadedAt`
- `lyrics_cache`: `cacheKey`, `trackTitle`, `artistName`, `syncedLrc`, `plainLyrics`, `provider`, `isManualEdit`, `updatedAt`
- `radio_stations`: `id`, `name`, `imageUrl`, `streamUrl`, `genre`, `country`, `isLiked`, `lastPlayedAt`
- `music_providers`: `id`, `name`, `isEnabled`, `configJson`, `updatedAt`
- `equalizer_presets`: `id`, `name`, `isBuiltIn`, `bandGainsJson`, `bassBoostDb`
- `smart_playlist_rules`: `id`, `playlistId`, `field`, `operator`, `value`
- `user_settings`: `key`, `valueJson`
- `search_history`: `query`, `searchedAt`
- `local_sync_peers`: `deviceId`, `name`, `sharedSecretHex`, `lastSeenAt`, `lastSyncedAt`
- `sync_journal`: `category`, `docJson`, `updatedAt`
