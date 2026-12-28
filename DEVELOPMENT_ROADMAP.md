# Development Roadmap — Musify for macOS

| Phase | Name | Key Deliverables | Status |
|---|---|---|---|
| **Phase 1** | Repository Audit | `ORIGINAL_FEATURE_INVENTORY.md`, `MACOS_FEATURE_MAPPING.md`, `PROVIDER_COMPATIBILITY.md` | Complete |
| **Phase 2** | Architecture | `ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `FEATURE_PARITY.md`, SwiftPM project setup, GRDB schema & models | In Progress |
| **Phase 3** | Design System | Neobrutalism tokens (colors, borders, shadows, Space Grotesk/Inter/IBM Plex Mono/JetBrains Mono) & 25+ `Neo*` components | Pending |
| **Phase 4** | UI Implementation | `NavigationSplitView`, persistent bottom player, all 17+ screens with loading/empty/error/offline states | Pending |
| **Phase 5** | Audio Engine | `AVAudioEngine` + `AVPlayer` playback, queue persistence, gapless local playback, output device selection | Pending |
| **Phase 6** | Music Sources | `ProviderManager`, `YouTubeProvider`, `YouTubeMusicProvider`, curated DBs, search aggregation & cancellation | Pending |
| **Phase 7** | Library & Playlists | Local file/folder import, security-scoped bookmarks, `AVAsset` metadata, playlists, folders, smart playlists, Spotify CSV import | Pending |
| **Phase 8** | Advanced Features | Download manager, Lyrics (LRCLIB + fallbacks + editor), 10-band EQ (`AVAudioUnitEQ`), Radio, Listening Stats/Time Machine/Wrapped, SponsorBlock | Pending |
| **Phase 9** | macOS Integration | `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`, `NSUserNotification`/UNUserNotification, Menu Bar player, Floating Mini-Player, Full-Screen Player, Shortcuts, Launch at Login | Pending |
| **Phase 10** | Local Sync | UDP `53531` discovery, SRP-6a PIN pairing, AES-256-GCM transport, CRDT merge across 6 categories | Pending |
| **Phase 11** | Testing | Unit, integration, reliability, and UI tests in XCTest covering audio, library, providers, playlists, macOS integration, sync | Pending |
| **Phase 12** | Open-Source Release | `README.md`, `LICENSE` (GPL-3.0), `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CHANGELOG.md`, Universal `.app` & `.dmg` build script, Sparkle & Homebrew Cask templates | Pending |
