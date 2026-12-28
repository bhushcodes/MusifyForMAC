# Original Musify Feature Inventory

**Reference Repository**: `https://github.com/gokadzev/Musify.git`  
**Audited Version**: `10.8.3+193` (Flutter / Dart)  
**License**: GNU General Public License v3.0 (GPL-3.0)

This inventory catalogs every feature, screen, service, provider, and setting discovered by inspecting the original repository source tree under `lib/` and `packages/`.

---

## 1. Navigation & App Shell

| Feature | Source Location | Description |
|---|---|---|
| Responsive Navigation Shell | `lib/screens/bottom_navigation_page.dart` | `NavigationBar` on narrow screens, `NavigationRail` on >=600px. Tabs: Home, Search (hidden in offline mode), Library, Settings. |
| Persistent Mini-Player | `lib/widgets/mini_player.dart` | Persistent bottom playback bar showing artwork, title, artist, play/pause, next, and tap-to-open Now Playing. |
| Keyboard Shortcuts (Desktop) | `lib/widgets/desktop_shortcuts.dart` | Play/Pause, Next/Previous, Volume, Search sheet shortcuts. |
| Deep Linking / Sharing Intent | `lib/utilities/sharing_intent.dart` | Handles incoming shared URLs/intents (`app_links`, `receive_sharing_intent`). |

---

## 2. Home & Discovery

| Feature | Source Location | Description |
|---|---|---|
| Home Screen | `lib/screens/home_page.dart` | Announcement banner, Suggested Playlists (from `playlistsDB`), Back to Favorites (liked playlists), Current Month Time Machine card + Wrapped button, Recommended For You songs. |
| Search Screen | `lib/screens/search_page.dart` | Debounced (300ms) YouTube search suggestions, persistent search history (up to 30 items, long-press delete), parallel search across Radio Stations, Artists (top 3), Songs, Albums, Playlists. |
| Artist Page | `lib/screens/artist_page.dart`, `lib/services/artist_service.dart` | Artist hero artwork, monthly listeners, Play/Shuffle full catalog, Like/Download catalog, Top Songs (with play counts), Albums shelf, Singles & EPs shelf, Related Artists shelf, pull-to-refresh. |
| Playlist / Album Page | `lib/screens/playlist_page.dart` | Displays YouTube playlists, albums (`albumsDB`), custom playlists, or artist catalogs. Collapsing header, Play/Shuffle, Download/Cancel/Delete offline, Like/Pin, Edit title/image, Share (base64url compact JSON), Export/Remove, search filter, sort chips (`default_`, `title`, `artist`, `dateAdded`), playlist-seeded recommendations. |

---

## 3. Audio Playback & Queue

| Feature | Source Location | Description |
|---|---|---|
| Audio Service | `lib/services/audio_service.dart` | `just_audio` + `audio_service` + `just_audio_media_kit` (desktop). Play, pause, resume, seek, next, previous, shuffle, repeat (`none`, `all`, `one`), volume, sleep timer. |
| Queue Management | `lib/widgets/queue_list_view.dart`, `lib/utilities/queue_entry_utils.dart` | Add to queue, play next, remove, reorder, clear queue, upcoming tracks list. |
| Stream Resolution & Caching | `lib/services/common_services.dart`, `lib/constants/clients.dart` | Uses `youtube_explode_dart` with `visionOs` -> `iosProducer` fallback clients; caches stream URLs in Hive `'cache'` (3h TTL, `HEAD` validation after 1h, `expire` param check). |
| Now Playing Screen | `lib/screens/now_playing_page.dart` | Desktop split view (artwork/controls + persistent queue panel); mobile portrait/landscape; `FlipCard` artwork <-> lyrics; bottom actions (Make Offline, Sleep Timer, Add to Playlist, Queue, Like, Lyrics, Audio Quality badge, More). |
| SponsorBlock Integration | `lib/services/audio_service.dart`, `lib/services/common_services.dart` | Queries `https://sponsor.ajay.app/api/skipSegments` (`sponsor`, `selfpromo`, `interaction`, `intro`, `outro`, `music_offtopic`), merges segments, skips via `ClippingAudioSource` + `ConcatenatingAudioSource`. Caches segments for offline downloads. |
| Desktop Media Controls | `lib/services/linux_media_controls.dart`, `lib/services/windows_media_controls.dart`, `lib/services/desktop_media_artwork.dart` | MPRIS (Linux) and SMTC (Windows) media key & metadata integration. |

---

## 4. Library, Playlists & Local Files

| Feature | Source Location | Description |
|---|---|---|
| Library Screen | `lib/screens/library_page.dart` | Pinned playlists (up to 5), Custom Playlists & Folders, quick links to Recently Played, Liked Songs, Offline Songs, Radio Stations, Local Files, Offline Playlists, Added YouTube Playlists, Liked Playlists, Liked Artists. |
| User Songs Screen | `lib/screens/user_songs_page.dart` | Unified view for Liked Songs (`liked`), Offline Songs (`offline` with sort chips), Recently Played (`recents`, up to 100 items, clear button). Play/Shuffle, search filter. |
| Playlist Folders | `lib/screens/playlist_folder_page.dart`, `lib/services/playlists_manager.dart` | Create, rename, delete folders; organize custom playlists inside folders. |
| Playlist Sharing | `lib/services/playlist_sharing.dart` | Encodes/decodes playlists as compact base64url JSON links. |
| Spotify Playlist Import | `lib/screens/import_spotify_playlist_page.dart` | Guides user to export CSV (e.g. Chosic), accepts `.csv` upload or pasted CSV text, matches tracks in batches of 12 via `ytMusicClient.music.searchSong`, creates custom playlist, copies unmatched tracks to clipboard. |
| Local Audio Files | `lib/screens/local_files_page.dart`, `lib/services/local_files_service.dart` | Adds local audio files (`mp3`, `m4a`, `aac`, `flac`, `ogg`, `opus`, `wav`) via file picker (`local:` prefix), extracts embedded metadata/artwork (`audio_metadata_reader`), plays without copying, removes references. |

---

## 5. Offline Downloads

| Feature | Source Location | Description |
|---|---|---|
| Single Track Offline | `lib/services/common_services.dart` | Downloads audio stream + artwork + SponsorBlock segments to app data directory; registers in `userNoBackup/offlineSongs`. |
| Playlist Offline Download | `lib/services/playlist_download_service.dart` | Batch downloads playlist tracks with progress, cancel, and delete offline support. |

---

## 6. Lyrics

| Feature | Source Location | Description |
|---|---|---|
| Lyrics Manager | `lib/services/lyrics_manager.dart`, `lib/services/lyrics/` | Query normalization (`lyrics_query.dart`), LRCLIB (`lrclib.net/api/search`) for synced LRC + plain lyrics, concurrent fallbacks (`api.lyrics.ovh`, `paroles.net`, `lyricsmania.com`), in-memory LRU cache (50 entries, 6h hit / 5m miss TTL). |
| Synced Lyrics View | `lib/widgets/now_playing/synced_lyrics_view.dart` | LRC parser (`[mm:ss.xx]`, `[offset:ms]`, `<word>` stripping), auto-scrolling current-line highlight, tap-to-seek. |

---

## 7. Equalizer

| Feature | Source Location | Description |
|---|---|---|
| Equalizer Screen & Engine | `lib/screens/equalizer_page.dart`, `lib/services/audio_service.dart` | Android-only (`AndroidEqualizer` via `just_audio`). Master toggle, 7 presets (`balanced`, `bassBoost`, `trebleBoost`, `vocal`, `rock`, `pop`, `electronic`), per-band dB sliders, Reset Bands. |

---

## 8. Radio

| Feature | Source Location | Description |
|---|---|---|
| Radio Stations Screen | `lib/screens/radio_stations_page.dart`, `lib/database/radio_stations.db.dart` | 20 curated `RadioStation` entries (`id`, `name`, `image`, `streamUrl`, `genre`), liked stations sorted first, live stream playback via `playRadioStream`. |

---

## 9. Listening Statistics, Time Machine & Wrapped

| Feature | Source Location | Description |
|---|---|---|
| Listening Stats Tracking | `lib/services/listening_stats_service.dart` | Tracks `Playing && Ready` duration; qualifies play count after 30s (or `max(500ms, duration/2)` for <60s tracks). Excludes `local:` and radio. Retains 250 songs for current month, 15/month for history. |
| Time Machine | `lib/screens/time_machine_page.dart`, `lib/utilities/listening_stats_utils.dart` | Monthly recap cards with total minutes, top 5 songs (expandable to 30), shareable image export. |
| Wrapped (Annual Recap) | `lib/screens/wrapped_page.dart`, `lib/utilities/wrapped_utils.dart` | Available Nov 20 – Dec 31 and January. 7-card story UI (Intro, Minutes, Top Artist, Top Songs, Repeat Song, Months, Summary) with repeat-level classification. |

---

## 10. Local Network Synchronization

| Feature | Source Location | Description |
|---|---|---|
| LAN Discovery & Pairing | `lib/services/local_sync_service.dart`, `lib/services/local_sync/sync_pairing.dart` | UDP broadcast discovery on port `53531`; HTTP server on ephemeral port; SRP-6a (RFC 5054 2048-bit) 6-digit PIN pairing + HKDF-SHA256. |
| Encrypted Sync & CRDT Merge | `lib/services/local_sync/sync_security.dart`, `sync_merge.dart` | Gzip + AES-256-GCM payloads; Lamport-clock CRDT cell store with tombstones across 6 categories (`favourites`, `playlists`, `recent`, `recap`, `searches`, `radio`); auto-sync every 30m + debounced edits; restore guard. |

---

## 11. Proxy, Updates, Backup & Settings

| Feature | Source Location | Description |
|---|---|---|
| Proxy Manager | `lib/services/proxy_manager.dart` | Fetches public HTTP/HTTPS proxies from 5 lists, validates against YouTube manifest lookup (5s timeout), 30m blocklist for failed proxies. |
| Update Manager & Announcements | `lib/services/update_manager.dart` | Checks `raw.githubusercontent.com/gokadzev/Musify/update/check.json` and GitHub Releases API; displays announcement banner. |
| Backup & Restore | `lib/services/data_manager.dart`, `lib/services/backup_library_merge.dart` | Export/import backup archive with Replace or Merge mode. |
| Settings | `lib/screens/settings_page.dart`, `lib/services/settings_manager.dart` | 26+ persisted settings covering theme, accent color, audio quality, offline mode, SponsorBlock, proxy, lyrics, EQ, local sync, clear cache/history/stats/downloads, logs, about. |
