import SwiftUI

public struct PersistentPlayerBar: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var playback: PlaybackCoordinator
    @ObservedObject var audioEngine: AudioEngine
    @ObservedObject var outputManager: AudioOutputDeviceManager

    @Binding var showLyricsSheet: Bool
    @Binding var showQueueSheet: Bool
    @Binding var showEqualizerSheet: Bool

    @State private var isSeeking = false
    @State private var seekDraft: Double = 0
    @State private var showOutputPopover = false

    public init(
        playback: PlaybackCoordinator,
        audioEngine: AudioEngine,
        outputManager: AudioOutputDeviceManager,
        showLyricsSheet: Binding<Bool>,
        showQueueSheet: Binding<Bool>,
        showEqualizerSheet: Binding<Bool>
    ) {
        self.playback = playback
        self.audioEngine = audioEngine
        self.outputManager = outputManager
        self._showLyricsSheet = showLyricsSheet
        self._showQueueSheet = showQueueSheet
        self._showEqualizerSheet = showEqualizerSheet
    }

    public var body: some View {
        HStack(spacing: 16) {
            // LEFT: Artwork, Title, Artist, Favorite, More
            HStack(spacing: 12) {
                NeoArtworkView(
                    urlString: playback.currentTrack?.artworkUrl,
                    fallbackIcon: playback.currentTrack?.sourceType == .radio ? "antenna.radiowaves.left.and.right" : "music.note",
                    accentColor: NeoColor.electricYellow,
                    size: 52
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(playback.currentTrack?.title ?? "Not Playing")
                            .font(NeoFont.heading(14, weight: .bold))
                            .foregroundStyle(NeoColor.textPrimary(colorScheme))
                            .lineLimit(1)
                        if audioEngine.state == .loading {
                            NeoBadge("LOAD", color: NeoColor.skyBlue)
                        } else if playback.currentTrack?.isLive == true {
                            NeoBadge("LIVE", color: NeoColor.coral)
                        } else if audioEngine.state == .playing {
                            NeoBadge("PLAY", color: NeoColor.limeGreen)
                        }
                    }
                    Text(playback.currentTrack?.artist ?? "Select a track to start")
                        .font(NeoFont.body(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        .lineLimit(1)
                }
                .frame(minWidth: 140, maxWidth: 230, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    if playback.currentTrack != nil {
                        container.showFullScreenPlayer = true
                    }
                }

                if let track = playback.currentTrack {
                    let isFav = playback.favoriteIds.contains(track.id)
                    NeoIconButton(
                        icon: isFav ? "heart.fill" : "heart",
                        size: 30,
                        color: isFav ? NeoColor.coral : NeoColor.white,
                        accessibilityLabel: "Toggle favorite"
                    ) {
                        playback.toggleFavorite(track)
                    }

                    Menu {
                        Button("Download for Offline") {
                            container.downloadManager.downloadTrack(track, quality: playback.audioQuality)
                            container.showToast("Download started")
                        }
                        Button("Add to Queue") {
                            playback.addToQueue(track)
                        }
                        Divider()
                        Menu("Sleep Timer") {
                            Button("Off") { playback.setSleepTimer(minutes: nil) }
                            Button("15 minutes") { playback.setSleepTimer(minutes: 15) }
                            Button("30 minutes") { playback.setSleepTimer(minutes: 30) }
                            Button("60 minutes") { playback.setSleepTimer(minutes: 60) }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(NeoColor.black)
                            .frame(width: 30, height: 30)
                            .background(NeoColor.white)
                            .overlay(Rectangle().stroke(NeoColor.border(colorScheme), lineWidth: 2))
                    }
                    .menuStyle(.borderlessButton)
                    .frame(width: 30, height: 30)
                }
            }
            .frame(minWidth: 260, alignment: .leading)

            Spacer(minLength: 8)

            // CENTER: Controls + Progress
            VStack(spacing: 6) {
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

                HStack(spacing: 8) {
                    Text(TimeFormatter.formatDuration(seconds: isSeeking ? seekDraft : audioEngine.currentTime))
                        .font(NeoFont.mono(11, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        .frame(width: 44, alignment: .trailing)

                    let dur = max(1.0, audioEngine.duration)
                    NeoSlider(
                        value: Binding(
                            get: { isSeeking ? seekDraft : audioEngine.currentTime },
                            set: { newVal in
                                seekDraft = newVal
                            }
                        ),
                        in: 0...dur,
                        accentColor: NeoColor.coral,
                        onEditingChanged: { editing in
                            isSeeking = editing
                            if !editing {
                                playback.seek(to: seekDraft)
                            }
                        }
                    )
                    .frame(minWidth: 220, maxWidth: 420)

                    Text(playback.currentTrack?.isLive == true ? "LIVE" : TimeFormatter.formatDuration(seconds: audioEngine.duration))
                        .font(NeoFont.mono(11, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        .frame(width: 44, alignment: .leading)
                }
            }

            Spacer(minLength: 8)

            // RIGHT: Lyrics, Queue, Output, Equalizer, Volume, Full-screen
            HStack(spacing: 8) {
                NeoIconButton(
                    icon: "quote.bubble",
                    size: 30,
                    color: NeoColor.white,
                    isSelected: showLyricsSheet,
                    accessibilityLabel: "Lyrics"
                ) {
                    showLyricsSheet.toggle()
                }

                NeoIconButton(
                    icon: "list.bullet",
                    size: 30,
                    color: NeoColor.white,
                    isSelected: showQueueSheet,
                    accessibilityLabel: "Queue"
                ) {
                    showQueueSheet.toggle()
                }

                NeoIconButton(
                    icon: "hifispeaker.2",
                    size: 30,
                    color: NeoColor.white,
                    isSelected: showOutputPopover,
                    accessibilityLabel: "Audio Output"
                ) {
                    outputManager.refreshDevices()
                    showOutputPopover.toggle()
                }
                .popover(isPresented: $showOutputPopover) {
                    NeoPopover {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("AUDIO OUTPUT")
                                .font(NeoFont.technical(11, weight: .bold))
                            ForEach(outputManager.devices) { dev in
                                Button {
                                    outputManager.selectDevice(dev)
                                    audioEngine.setOutputDevice(dev.id)
                                    showOutputPopover = false
                                } label: {
                                    HStack {
                                        Text(dev.name)
                                            .font(NeoFont.body(12, weight: .semibold))
                                        Spacer()
                                        if dev.id == outputManager.selectedDeviceID {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                    .padding(6)
                                    .background(dev.id == outputManager.selectedDeviceID ? NeoColor.limeGreen : Color.clear)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(width: 240)
                    }
                }

                NeoIconButton(
                    icon: "slider.vertical.3",
                    size: 30,
                    color: NeoColor.white,
                    isSelected: showEqualizerSheet || container.equalizerService.isEnabled,
                    accessibilityLabel: "Equalizer"
                ) {
                    showEqualizerSheet.toggle()
                }

                HStack(spacing: 4) {
                    Image(systemName: audioEngine.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 12, weight: .bold))
                    NeoSlider(value: $audioEngine.volume, in: 0...1, accentColor: NeoColor.limeGreen)
                        .frame(width: 72)
                }

                NeoIconButton(
                    icon: "arrow.up.left.and.arrow.down.right",
                    size: 30,
                    color: NeoColor.skyBlue,
                    accessibilityLabel: "Full-screen player"
                ) {
                    container.showFullScreenPlayer = true
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.16 : 0.55)), alignment: .top)
    }
}
