import SwiftUI

public struct QueueSheetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var playback: PlaybackCoordinator

    @State private var playlistName = ""
    @State private var showSavePrompt = false

    public init(playback: PlaybackCoordinator) {
        self.playback = playback
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("UP NEXT (\(playback.queue.count))")
                    .font(NeoFont.heading(16, weight: .bold))
                Spacer()
                if !playback.queue.isEmpty {
                    NeoButton("Save", icon: "square.and.arrow.down", color: NeoColor.limeGreen) {
                        showSavePrompt = true
                    }
                    NeoButton("Clear", icon: "trash", color: NeoColor.coral) {
                        playback.clearQueue()
                    }
                }
            }

            if playback.queue.isEmpty {
                NeoEmptyState(icon: "list.bullet", title: "Queue Empty", message: "Play a track or add songs to build your queue.")
            } else {
                List {
                    ForEach(Array(playback.queue.enumerated()), id: \.offset) { idx, track in
                        NeoQueueItem(
                            track: track,
                            isCurrent: idx == playback.currentIndex,
                            onPlay: { playback.play(track: track, inQueue: playback.queue) },
                            onRemove: { playback.removeFromQueue(at: idx) }
                        )
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                    .onMove { source, dest in
                        playback.moveQueueItem(from: source, to: dest)
                    }
                }
                .listStyle(.plain)
            }
        }
        .padding(16)
        .background(NeoColor.background(colorScheme))
        .sheet(isPresented: $showSavePrompt) {
            NeoDialog(title: "Save Queue as Playlist", onClose: { showSavePrompt = false }) {
                VStack(alignment: .leading, spacing: 12) {
                    NeoTextField("Playlist name", text: $playlistName)
                    NeoButton("Save", color: NeoColor.limeGreen) {
                        let name = playlistName.isEmpty ? "Queue Mix" : playlistName
                        Task {
                            await playback.saveQueueAsPlaylist(title: name)
                            await container.playlistService.refresh()
                            showSavePrompt = false
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

public struct FullScreenPlayerView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var playback: PlaybackCoordinator
    @ObservedObject var audioEngine: AudioEngine

    @State private var rightTab: RightTab = .lyrics

    enum RightTab: String, CaseIterable {
        case lyrics = "Lyrics"
        case queue = "Queue"
        case eq = "Equalizer"
    }

    public init(playback: PlaybackCoordinator, audioEngine: AudioEngine) {
        self.playback = playback
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("NOW PLAYING")
                    .font(NeoFont.technical(12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(NeoColor.electricYellow)
                    .foregroundStyle(NeoColor.black)
                    .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 2))
                Spacer()
                NeoIconButton(icon: "xmark", size: 34, color: NeoColor.coral, accessibilityLabel: "Close full-screen player") {
                    container.showFullScreenPlayer = false
                }
            }
            .padding(20)

            HStack(spacing: 28) {
                // Left: Large Artwork & Controls
                VStack(spacing: 18) {
                    NeoArtworkView(urlString: playback.currentTrack?.artworkUrl, accentColor: NeoColor.lavender, size: 300)

                    VStack(spacing: 4) {
                        Text(playback.currentTrack?.title ?? "Not Playing")
                            .font(NeoFont.display(24, weight: .bold))
                            .lineLimit(1)
                        Text(playback.currentTrack?.artist ?? "—")
                            .font(NeoFont.body(15, weight: .semibold))
                            .foregroundStyle(NeoColor.textSecondary(colorScheme))
                            .lineLimit(1)
                    }

                    let dur = max(1.0, audioEngine.duration)
                    VStack(spacing: 4) {
                        NeoSlider(
                            value: Binding(get: { audioEngine.currentTime }, set: { playback.seek(to: $0) }),
                            in: 0...dur,
                            accentColor: NeoColor.coral
                        )
                        HStack {
                            Text(TimeFormatter.formatDuration(seconds: audioEngine.currentTime))
                                .font(NeoFont.mono(11, weight: .medium))
                            Spacer()
                            Text(TimeFormatter.formatDuration(seconds: audioEngine.duration))
                                .font(NeoFont.mono(11, weight: .medium))
                        }
                    }
                    .frame(width: 320)

                    NeoPlayerControls(
                        isPlaying: audioEngine.state == .playing,
                        isShuffle: playback.isShuffle,
                        repeatMode: playback.repeatMode,
                        onPrevious: { playback.previous() },
                        onPlayPause: { playback.togglePlayPause() },
                        onNext: { playback.next() },
                        onToggleShuffle: { playback.toggleShuffle() },
                        onCycleRepeat: { playback.cycleRepeatMode() }
                    )
                }
                .frame(maxWidth: .infinity)

                // Right: Lyrics / Queue / EQ
                VStack(spacing: 12) {
                    NeoSegmentedControl(
                        options: RightTab.allCases.map { ($0, $0.rawValue) },
                        selection: $rightTab
                    )
                    Group {
                        switch rightTab {
                        case .lyrics:
                            LyricsView(playback: playback, audioEngine: audioEngine)
                        case .queue:
                            QueueSheetView(playback: playback)
                        case .eq:
                            EqualizerView(eq: container.equalizerService)
                        }
                    }
                    .neoSurface(borderWidth: 3, shadowOffset: 6)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 28)
        }
        .background(NeoColor.background(colorScheme))
    }
}

public struct MiniPlayerView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var playback: PlaybackCoordinator
    @ObservedObject var audioEngine: AudioEngine

    @State private var artworkOnly = false
    @State private var compactMode = false

    public init(playback: PlaybackCoordinator, audioEngine: AudioEngine) {
        self.playback = playback
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                NeoArtworkView(urlString: playback.currentTrack?.artworkUrl, size: artworkOnly ? 160 : 54)
                if !artworkOnly {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(playback.currentTrack?.title ?? "Not Playing")
                            .font(NeoFont.heading(14, weight: .bold))
                            .lineLimit(1)
                        Text(playback.currentTrack?.artist ?? "—")
                            .font(NeoFont.body(12, weight: .medium))
                            .foregroundStyle(NeoColor.textSecondary(colorScheme))
                            .lineLimit(1)
                    }
                    Spacer()
                }
            }

            if !compactMode && !artworkOnly {
                let dur = max(1.0, audioEngine.duration)
                NeoProgressBar(progress: audioEngine.currentTime / dur, color: NeoColor.coral, height: 8)
            }

            HStack {
                NeoIconButton(icon: "backward.fill", size: 28, accessibilityLabel: "Previous") { playback.previous() }
                NeoIconButton(icon: audioEngine.state == .playing ? "pause.fill" : "play.fill", size: 32, color: NeoColor.electricYellow, accessibilityLabel: "Play/Pause") { playback.togglePlayPause() }
                NeoIconButton(icon: "forward.fill", size: 28, accessibilityLabel: "Next") { playback.next() }
                Spacer()
                NeoIconButton(icon: artworkOnly ? "rectangle.compress.vertical" : "photo", size: 26, isSelected: artworkOnly, accessibilityLabel: "Artwork only") {
                    artworkOnly.toggle()
                }
                NeoIconButton(icon: compactMode ? "arrow.up.left.and.arrow.down.right" : "rectangle.split.1x2", size: 26, isSelected: compactMode, accessibilityLabel: "Compact mode") {
                    compactMode.toggle()
                }
            }
        }
        .padding(12)
        .background(NeoColor.background(colorScheme))
    }
}

public struct MenuBarPlayerView: View {
    @ObservedObject var playback: PlaybackCoordinator
    @ObservedObject var audioEngine: AudioEngine

    public init(playback: PlaybackCoordinator, audioEngine: AudioEngine) {
        self.playback = playback
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                NeoArtworkView(urlString: playback.currentTrack?.artworkUrl, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(playback.currentTrack?.title ?? "Musify Idle")
                        .font(NeoFont.heading(13, weight: .bold))
                        .lineLimit(1)
                    Text(playback.currentTrack?.artist ?? "No track playing")
                        .font(NeoFont.body(11, weight: .medium))
                        .lineLimit(1)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                NeoIconButton(icon: "backward.fill", size: 28, accessibilityLabel: "Previous") { playback.previous() }
                NeoIconButton(icon: audioEngine.state == .playing ? "pause.fill" : "play.fill", size: 32, color: NeoColor.electricYellow, accessibilityLabel: "Play/Pause") { playback.togglePlayPause() }
                NeoIconButton(icon: "forward.fill", size: 28, accessibilityLabel: "Next") { playback.next() }
            }
        }
        .padding(12)
        .frame(width: 260)
    }
}
