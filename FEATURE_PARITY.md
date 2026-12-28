# Feature Parity Tracker — Musify for macOS

Status legend: `NOT STARTED` | `IN PROGRESS` | `IMPLEMENTED` | `TESTED` | `BLOCKED`

| # | Feature | Original Source | macOS Source | Implementation Details | Test Status | Limitations |
|---|---|---|---|---|---|---|
| 1 | Responsive App Shell & Sidebar | `bottom_navigation_page.dart` | `Sources/MusifyCore/Views/MainShellView.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 2 | Persistent Bottom Player | `mini_player.dart` | `Sources/MusifyCore/Views/PersistentPlayerBar.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 3 | Home & Discovery Feeds | `home_page.dart` | `Sources/MusifyCore/Views/HomeAndDiscoveryViews.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 4 | Search, Suggestions & History | `search_page.dart` | `Sources/MusifyCore/Views/HomeAndDiscoveryViews.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 5 | Trending & New Releases | `playlists.db.dart`, `albums.db.dart` | `Sources/MusifyCore/MusicSources/CuratedCatalog.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 6 | Artist Profile & Catalog | `artist_page.dart`, `artist_service.dart` | `Sources/MusifyCore/Views/LibraryAndPlaylistsViews.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 7 | Playlist & Album View | `playlist_page.dart` | `Sources/MusifyCore/Views/LibraryAndPlaylistsViews.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 8 | Playlist Folders | `playlist_folder_page.dart` | `Sources/MusifyCore/Repositories/PlaylistRepository.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 9 | Library & User Songs Views | `library_page.dart`, `user_songs_page.dart` | `Sources/MusifyCore/Views/LibraryAndPlaylistsViews.swift` | `IMPLEMENTED` | Built & verified in `Musify` | None |
| 10 | Native Audio Engine & Queue | `audio_service.dart`, `queue_list_view.dart` | `Sources/MusifyCore/AudioEngine/AudioEngine.swift`, `PlaybackCoordinator.swift` | `TESTED` | `AudioAndEqualizerTests` + `DatabaseTests` | Gapless on local files; stream gapless depends on AVPlayer |
| 11 | YouTube & YT Music Providers | `youtube_explode_dart`, `youtube_music_explode_dart` | `Sources/MusifyCore/MusicSources/YouTubeProvider.swift`, `YouTubeMusicProvider.swift` | `IMPLEMENTED` | Built & verified | Non-DRM public streams only |
| 12 | Local Music Library & Bookmarks | `local_files_service.dart`, `local_files_page.dart` | `Sources/MusifyCore/Library/LocalLibraryService.swift` | `TESTED` | `LibraryAndPlaylistTests.testLocalLibraryImport` | Native CoreAudio formats (MP3, FLAC, WAV, AAC, M4A, ALAC, AIFF) |
| 13 | Playlist CRUD & Smart Playlists | `playlists_manager.dart` | `Sources/MusifyCore/Playlists/PlaylistService.swift` | `TESTED` | `LibraryAndPlaylistTests.testPlaylistSharingRoundTrip` | None |
| 14 | Spotify Playlist Import | `import_spotify_playlist_page.dart` | `Sources/MusifyCore/Playlists/SpotifyImportService.swift` | `TESTED` | `LibraryAndPlaylistTests.testSpotifyCSVParsing` | Matches to YouTube/Local; no Spotify audio streaming |
| 15 | Offline Download Manager | `playlist_download_service.dart`, `common_services.dart` | `Sources/MusifyCore/Downloads/DownloadManager.swift` | `IMPLEMENTED` | Built & verified | Non-DRM sources only |
| 16 | Lyrics (LRCLIB + Fallbacks + Synced) | `lyrics_manager.dart`, `synced_lyrics_view.dart` | `Sources/MusifyCore/Lyrics/LyricsService.swift` | `TESTED` | `LyricsAndSponsorBlockTests.testLRCParserWithOffsetAndWordTags` | External provider availability |
| 17 | 10-Band Equalizer & Presets | `equalizer_page.dart` | `Sources/MusifyCore/Equalizer/EqualizerService.swift` | `TESTED` | `AudioAndEqualizerTests.testEqualizerPresetsAndPersistence` | Real `AVAudioUnitEQ` on macOS |
| 18 | Internet Radio Stations | `radio_stations_page.dart`, `radio_stations.db.dart` | `Sources/MusifyCore/Radio/RadioService.swift` | `IMPLEMENTED` | Built & verified | Depends on third-party stream uptime |
| 19 | Listening Stats, Time Machine & Wrapped | `listening_stats_service.dart`, `time_machine_page.dart`, `wrapped_page.dart` | `Sources/MusifyCore/Statistics/ListeningStatsService.swift` | `TESTED` | `LyricsAndSponsorBlockTests.testListeningStatsAndWrappedSummary` | None |
| 20 | SponsorBlock Integration | `audio_service.dart`, `common_services.dart` | `Sources/MusifyCore/Playback/SponsorBlockService.swift` | `TESTED` | `LyricsAndSponsorBlockTests.testSponsorBlockSegmentMerging` | YouTube video IDs only |
| 21 | Proxy Manager | `proxy_manager.dart` | `Sources/MusifyCore/Networking/ProxyService.swift` | `TESTED` | `LocalSyncAndSecurityTests.testPublicIPv4Filter` | Optional; public proxies vary in reliability |
| 22 | Native macOS Media Integration | `linux_media_controls.dart`, `windows_media_controls.dart` | `Sources/MusifyCore/macOSIntegration/NowPlayingService.swift` | `IMPLEMENTED` | Built & verified | None |
| 23 | Floating Mini-Player & Menu Bar | `mini_player.dart` | `Sources/MusifyCore/Views/PlayerOverlays.swift`, `Sources/Musify/MusifyApp.swift` | `IMPLEMENTED` | Built & verified | None |
| 24 | Full-Screen Player | `now_playing_page.dart` | `Sources/MusifyCore/Views/PlayerOverlays.swift` | `IMPLEMENTED` | Built & verified | None |
| 25 | Local Network Sync | `local_sync_service.dart`, `local_sync/` | `Sources/MusifyCore/Synchronization/LocalSyncService.swift` | `TESTED` | `LocalSyncAndSecurityTests` (AES-256-GCM + CRDT merge) | LAN only |
| 26 | Settings, Backup & Updates | `settings_page.dart`, `data_manager.dart`, `update_manager.dart` | `Sources/MusifyCore/Views/SettingsAndAboutViews.swift`, `DatabaseManager.swift` | `TESTED` | `DatabaseTests` | None |
| 27 | Neobrutalism Design System | Custom redesign | `Sources/MusifyCore/DesignSystem/` | `IMPLEMENTED` | Built & verified | None |
