# Provider Compatibility Matrix

This document details every music, metadata, lyrics, radio, and utility provider found in the original Musify repository, its APIs/authentication, legal/platform compatibility on macOS, and how it is implemented in **Musify for macOS**.

---

## 1. YouTube & YouTube Music (Innertube)

- **Original Implementation**:
  - `packages/youtube_explode_dart`: Direct Innertube `/youtubei/v1/player`, `/youtubei/v1/search`, `/youtubei/v1/browse`, `/youtubei/v1/next` using `YoutubeApiClient.visionOs` and `YoutubeApiClient.iosProducer` fallback clients.
  - `packages/youtube_music_explode_dart`: Innertube `music.youtube.com/youtubei/v1/search` and `/browse` (`WEB_REMIX` client) for artist profiles, monthly listeners, top songs, albums, singles/EPs, and related artists.
- **Authentication**: None required for public catalog & stream manifest resolution.
- **macOS Native Implementation**:
  - `YouTubeProvider` and `YouTubeMusicProvider` implemented in Swift using `URLSession` against Innertube JSON endpoints, with `visionOs` -> `iosProducer` client fallback for audio-only stream manifests, plus `WEB_REMIX` client for YouTube Music artist/album browsing and search.
- **Limitations & Terms**:
  - Only accesses publicly available non-DRM streams. Does not bypass DRM, age-restricted auth gates, or YouTube Premium-only streams.
  - Stream URLs expire (typically ~6 hours); cached with 3h TTL and `HEAD` / `expire` param validation.

---

## 2. Curated Catalog Databases (`playlistsDB`, `albumsDB`)

- **Original Implementation**: Static Dart lists (`lib/database/playlists.db.dart`, `albums.db.dart`) containing YouTube playlist IDs (`ytid`), titles, `isAlbum` flags, and cover art URLs.
- **macOS Native Implementation**: Bundled JSON/Swift seed data (`CuratedCatalog.swift`) imported into SQLite on first launch, resolved dynamically via `YouTubeProvider`.
- **Limitations**: Static list unless updated with app releases; online resolution required to fetch tracklists (cached locally once loaded).

---

## 3. Spotify Playlist Import

- **Original Implementation**: `lib/screens/import_spotify_playlist_page.dart`. Does **not** use Spotify's streaming or private API; instructs users to export a CSV (via Chosic or similar) and matches tracks against YouTube Music (`searchSong` in batches of 12).
- **Authentication**: None required for CSV import.
- **macOS Native Implementation**:
  - `SpotifyImportService` supports:
    1. `.csv` file import (drag-and-drop or `NSOpenPanel`) and pasted CSV text.
    2. Public Spotify playlist URL metadata parsing (optional user-configured Spotify Client ID/Secret OAuth PKCE flow if provided in Provider Settings, never hardcoded).
    3. Multi-field track matching (Title + Artist + Album + Duration scoring) against active music providers, preserving order and reporting unmatched tracks.
- **Limitations**:
  - **No Spotify audio streaming**: Spotify DRM and Terms of Service prohibit third-party streaming without official SDK/Premium licensing. Playlist import only resolves matching tracks on permitted providers (YouTube Music / Local Library).

---

## 4. Radio Browser / Curated Radio Stations

- **Original Implementation**: `lib/database/radio_stations.db.dart` (20 curated stations with direct MP3/AAC HTTP/HTTPS stream URLs).
- **macOS Native Implementation**:
  - `RadioProvider` includes all 20 original curated stations + optional Radio Browser API (`https://de1.api.radio-browser.info/json/stations/...`) for browsing/searching stations by genre and country.
- **Limitations**:
  - Streams depend on third-party station uptime and macOS `AVPlayer`-supported codecs (MP3, AAC, HLS). Unsupported or dead streams surface clear error states without crashing.

---

## 5. Lyrics Providers

- **Original Implementation**: `lib/services/lyrics_manager.dart` + `lib/services/lyrics/`:
  1. **LRCLIB** (`https://lrclib.net/api/search`) — Free, open API returning synced LRC and plain lyrics.
  2. **lyrics.ovh** (`https://api.lyrics.ovh/v1/{artist}/{title}`) — Free JSON API for plain lyrics.
  3. **paroles.net** — HTML scrape fallback.
  4. **lyricsmania.com** — HTML scrape fallback.
- **macOS Native Implementation**:
  - Modular `LyricsProvider` protocol with `LRCLibProvider`, `LyricsOvhProvider`, `ParolesNetProvider`, and `LyricsManiaProvider`, configurable in Settings, backed by persistent SQLite `LyricsCache` and manual lyrics editing.
- **Limitations**:
  - External lyrics availability varies by track; HTML scrapers can break if upstream site markup changes.

---

## 6. SponsorBlock

- **Original Implementation**: `https://sponsor.ajay.app/api/skipSegments` (`sponsor`, `selfpromo`, `interaction`, `intro`, `outro`, `music_offtopic`).
- **macOS Native Implementation**: `SponsorBlockService` with configurable categories and enable/disable toggle.
- **Limitations**:
  - Applicable only to YouTube video IDs; not applicable to local files or internet radio.

---

## 7. Local Music Library

- **Original Implementation**: `local_files_service.dart` using `audio_metadata_reader`.
- **macOS Native Implementation**: `LocalLibraryService` using `AVAsset` / `AudioToolbox` metadata extraction, `NSOpenPanel`, drag-and-drop, security-scoped bookmarks (`URL.bookmarkData(options: .withSecurityScope)`), and folder monitoring.
- **Supported Formats**: MP3, FLAC, WAV, AAC, M4A, ALAC, AIFF (natively supported by CoreAudio / AVFoundation on macOS 13+).
- **Limitations**: OGG Vorbis / Opus in standalone containers are not natively supported by `AVPlayer` without third-party decoders; documented clearly during import if an unsupported file is encountered.

---

## 8. Proxy Lists

- **Original Implementation**: `ProxyManager` fetching public HTTP/HTTPS proxies from 5 community lists (`proxyscrape`, `geonode`, `roosterkid`, `spys.me`, `proxifly`).
- **macOS Native Implementation**: `ProxyService` supporting the same 5 sources + custom user-defined HTTP/HTTPS proxy, applied via `URLSessionConfiguration.connectionProxyDictionary`.
- **Limitations**: Public free proxies are unreliable and unencrypted for HTTP; disabled by default and gated behind an explicit user toggle.
