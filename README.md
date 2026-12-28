# MusifyForMAC

**MusifyForMAC** is a native macOS music streaming and offline audio workstation built with **Swift 6**, **SwiftUI**, **AppKit**, **AVFoundation**, **GRDB (SQLite)**, and a **Glassmorphism** design system — recreating the full feature set of [gokadzev/Musify](https://github.com/gokadzev/Musify) natively for macOS.

<p align="left">
  <a href="https://bhushcodes.github.io/musifyformacwebsite/"><img src="https://img.shields.io/badge/OFFICIAL_SITE-FFE500?style=for-the-badge&logo=safari&logoColor=0D0D0D" alt="Official Website" /></a>
  <a href="https://github.com/bhushcodes/MusifyForMAC/releases/download/v1.0.0/MusifyForMAC.dmg"><img src="https://img.shields.io/badge/DOWNLOAD_DMG-A3FF12?style=for-the-badge&logo=apple&logoColor=0D0D0D" alt="Download DMG" /></a>
  <a href="./MusifyForMAC.dmg"><img src="https://img.shields.io/badge/DIRECT_DMG_(8.8_MB)-0D0D0D?style=for-the-badge&logo=apple&logoColor=FFFFFF" alt="Direct DMG" /></a>
  <a href="https://onlychai.neocities.org/support?name=Bhushan%20Pawar&upi=7219678798%40yespop#"><img src="https://img.shields.io/badge/SUPPORT_ONLYCHAI-FF6B00?style=for-the-badge&logo=buymeacoffee&logoColor=FFFFFF" alt="Support on OnlyChai" /></a>
  <a href="https://instagram.com/bhushverse"><img src="https://img.shields.io/badge/@bhushverse-FF4FD8?style=for-the-badge&logo=instagram&logoColor=FFFFFF" alt="Instagram @bhushverse" /></a>
</p>

<p align="left">
  <img src="https://img.shields.io/badge/macOS-13.0%2B-0D0D0D?style=flat-square&logo=apple&logoColor=FFFFFF" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Swift-6.0-2979FF?style=flat-square&logo=swift&logoColor=FFFFFF" alt="Swift 6" />
  <img src="https://img.shields.io/badge/Version-1.0.0-00F0FF?style=flat-square" alt="Version 1.0.0" />
  <img src="https://img.shields.io/badge/License-GPL--3.0-FFE500?style=flat-square" alt="GPL-3.0" />
</p>

Target platform: **macOS 13.0 (Ventura) and later** (Apple Silicon & Intel where supported).

---

## Preview

<p align="center">
  <img src="./docs/assets/musify-screenshot.jpg" alt="MusifyForMAC running on macOS" width="100%" />
</p>

---

## Key Features

- **Native Hybrid Audio Engine (`AudioEngine/` & `Playback/`)**
  - Local and downloaded tracks play through `AVAudioEngine` -> `AVAudioPlayerNode` -> `AVAudioUnitEQ` -> `AVAudioUnitTimePitch` with sample-accurate seeking and CoreAudio output device selection (`AudioOutputDeviceManager`).
  - Remote YouTube & Internet Radio streams play through `AVPlayer` with custom Innertube HTTP headers (`AVURLAssetHTTPHeaderFieldsKey`).
  - Persistent queue management (add, play next, remove, reorder, clear, save queue as playlist, restore across restarts), Shuffle, Repeat (`none`, `all`, `one`), Sleep Timer, and **SponsorBlock** auto-skipping (`SponsorBlockService`).

- **YouTube & YouTube Music Providers (`MusicSources/`)**
  - Real Innertube integration (`YouTubeProvider` using `VISIONOS` / `IOS_PRODUCER` stream clients, and `YouTubeMusicProvider` using `WEB_REMIX`).
  - Debounced auto-search, search suggestions, persistent search history, artist discographies (top songs, albums, singles/EPs, related artists), and curated global charts (`CuratedCatalog`).
  - Optional public HTTP proxy fallback (`ProxyService`).

- **Spotify & Apple Music Playlist Copy & Sync (`Playlists/SpotifyImportService.swift`)**
  - Paste any public **Spotify** (`open.spotify.com/playlist/...`) or **Apple Music** (`music.apple.com/.../playlist/...`) playlist URL to copy its title, artwork, and tracks into MusifyForMAC.
  - One-click **Sync** on any imported playlist (or **Sync All**) to re-fetch and update tracks from the source URL.
  - Also supports `.csv` file import/paste and `musify://playlist/...` base64url share links (`PlaylistService`).

- **10-Band CoreAudio Equalizer (`Equalizer/`)**
  - Real-time `AVAudioUnitEQ` across 10 bands (`31Hz`–`16kHz`), Bass Boost, 10 built-in presets (`Flat`, `Rock`, `Pop`, `Jazz`, `Classical`, `Electronic`, `Hip-Hop`, `Acoustic`, `Vocal`, `Bass Boost`), custom preset saving, and Reset.

- **Synced Lyrics & Offline Downloads (`Lyrics/` & `Downloads/`)**
  - Fetches synced LRC (`[mm:ss.xx]`, `[offset:ms]`, click-to-seek) and plain lyrics from **LRCLIB** and **lyrics.ovh**, cached in SQLite with a built-in manual lyrics editor.
  - Download permitted tracks and playlists for offline playback with progress, cancel, retry, delete, storage tracking, and cached SponsorBlock segments.

- **Local Music Library (`Library/LocalLibraryService.swift`)**
  - Import MP3, FLAC, WAV, AAC, M4A, ALAC, and AIFF files or folders via native `NSOpenPanel` or drag-and-drop.
  - Extracts embedded `AVAsset` metadata & artwork and persists folder access with security-scoped bookmarks.

- **Radio, Listening Recap & LAN Sync (`Radio/`, `Statistics/`, `Synchronization/`)**
  - 20+ curated radio stations plus live **Radio Browser** directory search and favorites.
  - Real SQLite **Listening Recap** (30-second play qualification), genre distribution, monthly **Time Machine**, and **Wrapped** summary.
  - Serverless **Local Network Sync** with UDP `53531` discovery, 6-digit PIN pairing, AES-256-GCM encryption, and Lamport-clock CRDT merge.

- **macOS System Integration (`macOSIntegration/` & `MusifyApp.swift`)**
  - `MPNowPlayingInfoCenter` metadata & `MPRemoteCommandCenter` media keys.
  - Menu bar player (`MenuBarExtra`), floating **Mini-Player** (`Cmd+Shift+M`), **Full-Screen Player**, Launch at Login (`SMAppService`), and native keyboard shortcuts (`Space`, `Cmd+Left`, `Cmd+Right`, `Esc`).

---

## Architecture

```
Sources/
├── MusifyCore/                # Core library (testable via swift test)
│   ├── App/                   # AppContainer dependency injection & bootstrap
│   ├── AudioEngine/           # AVAudioEngine + AVPlayer hybrid playback & CoreAudio devices
│   ├── Core/                  # AppLogger, TimeFormatter, StringNormalizer
│   ├── Database/              # GRDB SQLite WAL schema & migrations (v1 + v2)
│   ├── DesignSystem/          # Glassmorphism theme, tokens, Neo* components
│   ├── Downloads/             # DownloadManager & offline storage
│   ├── Equalizer/             # 10-band AVAudioUnitEQ & presets
│   ├── Library/               # LocalLibraryService, security-scoped bookmarks, metadata
│   ├── Lyrics/                # LRCParser, LRCLIB, lyrics.ovh, SQLite cache
│   ├── Models/                # Track, Playlist, Artist, Album, Radio, Lyrics, Stats, Sync
│   ├── MusicSources/          # MusicProvider, ProviderManager, YouTube, YTMusic, CuratedCatalog
│   ├── Networking/            # ProxyService
│   ├── Playback/              # PlaybackCoordinator, SponsorBlockService
│   ├── Playlists/             # PlaylistService, Spotify & Apple Music Sync/Import
│   ├── Radio/                 # RadioService & Radio Browser client
│   ├── Repositories/          # Track, Playlist, Radio, Settings GRDB repositories
│   ├── Resources/             # AppIcon.icns, AppIcon.png, bundled SpaceGrotesk/Inter/JetBrainsMono
│   ├── Statistics/            # ListeningStatsService, Time Machine & Wrapped
│   ├── Synchronization/       # LocalSyncService (UDP discovery, AES-256-GCM, CRDT)
│   ├── Views/                 # MainShellView, PersistentPlayerBar, all feature & overlay views
│   └── macOSIntegration/      # NowPlayingService (MPNowPlayingInfoCenter & media keys)
└── Musify/                    # @main SwiftUI app target (WindowGroup, Mini-Player, MenuBarExtra)
Tests/
└── MusifyTests/               # XCTest suites (Audio, DB, Library, Sync, Lyrics, Live YouTube)
scripts/
└── build_app_and_dmg.sh       # Builds, signs, and packages MusifyForMAC.app & MusifyForMAC.dmg
```

---

## Build, Test & Installation

### Requirements
- macOS 13.0+
- Swift 6 toolchain (Xcode 16+ or Apple Command Line Tools)

### Run Tests
```bash
swift test
```

### Build `.app` Bundle & `.dmg` Installer
```bash
chmod +x scripts/build_app_and_dmg.sh
./scripts/build_app_and_dmg.sh
```
The signed application bundle and DMG are generated at:
- `.build/release/MusifyForMAC.app`
- `.build/release/MusifyForMAC.dmg`

### Install
1. Download [`MusifyForMAC.dmg`](https://github.com/bhushcodes/MusifyForMAC/releases/download/v1.0.0/MusifyForMAC.dmg) (or open `.build/release/MusifyForMAC.dmg`).
2. Drag **MusifyForMAC.app** into **Applications**.
3. Launch **MusifyForMAC** from Applications (if Gatekeeper prompts on an ad-hoc signed build, right-click → **Open**).

---

**Product Name:** `MusifyForMAC`  
**Bundle Identifier:** `com.musifyformac.macos`  
**License:** GPL-3.0
