# MusifyForMAC

A native **Swift 6 + SwiftUI + AppKit + AVFoundation + GRDB** music streaming and offline desktop music workstation for macOS 13 Ventura and newer, featuring a **Glassmorphism** interface and full feature parity with [gokadzev/Musify](https://github.com/gokadzev/Musify).

## Download

- **[Download MusifyForMAC.dmg (Direct Repo File)](./MusifyForMAC.dmg)**
- **[Download MusifyForMAC.dmg (v1.0.0 Release)](https://github.com/bhushanpawar/MusifyForMAC/releases/download/v1.0.0/MusifyForMAC.dmg)** — macOS 13 Ventura or newer
- **[All Releases](https://github.com/bhushanpawar/MusifyForMAC/releases)**

> Open `MusifyForMAC.dmg`, drag **MusifyForMAC.app** into **Applications**, and launch. (If macOS Gatekeeper warns on first launch for an ad-hoc signed build, right-click the app → **Open**.)

## Features

- **Neobrutalism Design System**: High-contrast electric palette, 2px–3px solid borders, crisp hard shadows, and tactile interactions across Light and Dark modes.
- **Native Audio Engine**: `AVAudioEngine` + `AVAudioPlayerNode` for local/offline files with real-time 10-band `AVAudioUnitEQ`, `AVAudioUnitTimePitch`, sample-accurate seeking, and `AVPlayer` for remote HTTP/HLS streams.
- **Music Providers**: YouTube & YouTube Music Innertube integration (search, suggestions, playlists, albums, artist profiles, related tracks), plus curated global playlists, albums, and 20+ internet radio stations.
- **Local Music Library**: Import MP3, FLAC, WAV, AAC, M4A, ALAC, and AIFF files or folders with drag-and-drop, security-scoped bookmarks, and `AVAsset` metadata/artwork extraction.
- **Playlist Management & Spotify CSV Import**: Create, duplicate, pin, folder-organize, share (`musify://playlist/...` base64url links), and import Spotify playlists from CSV without bypassing DRM.
- **Offline Download Manager**: Download permitted tracks and playlists with progress, cancel, retry, delete, storage tracking, and cached SponsorBlock segments.
- **Synced & Plain Lyrics**: LRCLIB synced LRC (`[mm:ss.xx]`, `[offset:ms]`, click-to-seek) + `lyrics.ovh` fallback, SQLite caching, and manual lyrics editing.
- **10-Band Equalizer**: Real `AVAudioUnitEQ` with 10 built-in presets, Bass Boost, and custom preset persistence.
- **Listening Recap (Time Machine & Wrapped)**: Real SQLite listening history with 30-second play qualification, genre distribution, monthly Time Machine, and annual Wrapped summary.
- **macOS Integration**: `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter` media keys, Menu Bar player, floating Mini-Player (`Cmd+Shift+M`), Full-Screen Player, and Launch at Login.
- **Local Network Sync**: LAN peer discovery (UDP `53531`), 6-digit PIN pairing, AES-256-GCM encryption, and Lamport-clock CRDT merge.

## Build & Run

```bash
# Build and run tests
swift test

# Run the app directly
swift run Musify

# Build .app bundle and .dmg
./scripts/build_app_and_dmg.sh
```

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Space` | Play / Pause |
| `Cmd + Left` | Previous Track |
| `Cmd + Right` | Next Track |
| `Cmd + Shift + M` | Open Mini-Player |
| `Escape` | Close Full-Screen Overlay |

## License

Licensed under **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE).
