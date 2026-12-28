import SwiftUI

public struct NeoMusicCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    let track: Track
    let isPlaying: Bool
    let isFavorite: Bool
    let onPlay: () -> Void
    let onToggleFavorite: (() -> Void)?
    let onAddToQueue: (() -> Void)?

    public init(
        track: Track,
        isPlaying: Bool = false,
        isFavorite: Bool = false,
        onPlay: @escaping () -> Void,
        onToggleFavorite: (() -> Void)? = nil,
        onAddToQueue: (() -> Void)? = nil
    ) {
        self.track = track
        self.isPlaying = isPlaying
        self.isFavorite = isFavorite
        self.onPlay = onPlay
        self.onToggleFavorite = onToggleFavorite
        self.onAddToQueue = onAddToQueue
    }

    public var body: some View {
        HStack(spacing: 12) {
            NeoArtworkView(urlString: track.artworkUrl, fallbackIcon: track.sourceType == .radio ? "antenna.radiowaves.left.and.right" : "music.note", accentColor: NeoColor.skyBlue, size: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(NeoFont.body(14, weight: .semibold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(track.artist)
                        .font(NeoFont.body(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        .lineLimit(1)
                    if let album = track.album, !album.isEmpty {
                        Text("• \(album)")
                            .font(NeoFont.body(11, weight: .medium))
                            .foregroundStyle(NeoColor.textSecondary(colorScheme).opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 8)

            if let format = track.format {
                NeoBadge(format, color: NeoColor.lavender)
            }

            if track.durationMs != nil && !track.isLive {
                Text(TimeFormatter.formatDuration(seconds: track.durationSeconds))
                    .font(NeoFont.mono(12, weight: .medium))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
            } else if track.isLive {
                NeoBadge("LIVE", color: NeoColor.coral)
            }

            if let onToggleFavorite {
                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isFavorite ? NeoColor.coral : NeoColor.textSecondary(colorScheme))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
            }

            if let onAddToQueue {
                Button(action: onAddToQueue) {
                    Image(systemName: "text.badge.plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add to queue")
            }

            Button(action: onPlay) {
                Image(systemName: isPlaying ? "speaker.wave.2.fill" : "play.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? NeoColor.white : NeoColor.black)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill((isPlaying ? NeoColor.limeGreen : NeoColor.electricYellow).opacity(0.55)))
                    .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Playing" : "Play track")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .neoSurface(
            borderWidth: 1,
            shadowOffset: isHovered ? 4 : 2,
            background: isPlaying ? NeoColor.electricYellow : (isHovered ? NeoColor.skyBlue.opacity(0.4) : nil),
            cornerRadius: 14
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onPlay)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

public struct NeoAlbumCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    let title: String
    let subtitle: String
    let artworkUrl: String?
    let badge: String?
    let accentColor: Color
    let onTap: () -> Void

    public init(
        title: String,
        subtitle: String,
        artworkUrl: String?,
        badge: String? = nil,
        accentColor: Color = NeoColor.lavender,
        onTap: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.artworkUrl = artworkUrl
        self.badge = badge
        self.accentColor = accentColor
        self.onTap = onTap
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                NeoArtworkView(urlString: artworkUrl, fallbackIcon: "square.stack", accentColor: accentColor, size: 156)
                    .overlay(alignment: .bottomTrailing) {
                        if isHovered {
                            Image(systemName: "play.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(NeoColor.white)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(.ultraThinMaterial))
                                .background(Circle().fill(NeoColor.electricYellow.opacity(0.65)))
                                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                                .shadow(color: Color.black.opacity(0.25), radius: 6, x: 0, y: 3)
                                .padding(8)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                if let badge {
                    NeoBadge(badge, color: NeoColor.electricYellow)
                        .padding(6)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(NeoFont.heading(14, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    .lineLimit(1)
                Text(subtitle)
                    .font(NeoFont.body(12, weight: .medium))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
                    .lineLimit(1)
            }
            .frame(width: 156, alignment: .leading)
        }
        .padding(10)
        .neoSurface(borderWidth: 1, shadowOffset: isHovered ? 6 : 3, cornerRadius: 18)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeOut(duration: 0.16), value: isHovered)
        .onTapGesture(perform: onTap)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

public struct NeoArtistCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    let name: String
    let subtitle: String?
    let artworkUrl: String?
    let onTap: () -> Void

    public init(name: String, subtitle: String? = nil, artworkUrl: String?, onTap: @escaping () -> Void) {
        self.name = name
        self.subtitle = subtitle
        self.artworkUrl = artworkUrl
        self.onTap = onTap
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NeoArtworkView(urlString: artworkUrl, fallbackIcon: "person.fill", accentColor: NeoColor.coral, size: 140)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(NeoFont.heading(14, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(NeoFont.mono(11, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                        .lineLimit(1)
                }
            }
            .frame(width: 140, alignment: .leading)
        }
        .padding(10)
        .neoSurface(borderWidth: 1, shadowOffset: isHovered ? 6 : 3, cornerRadius: 18)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeOut(duration: 0.16), value: isHovered)
        .onTapGesture(perform: onTap)
        .onHover { isHovered = $0 }
    }
}

public struct NeoPlaylistCard: View {
    let title: String
    let subtitle: String
    let artworkUrl: String?
    let isPinned: Bool
    let onTap: () -> Void

    public init(title: String, subtitle: String, artworkUrl: String?, isPinned: Bool = false, onTap: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.artworkUrl = artworkUrl
        self.isPinned = isPinned
        self.onTap = onTap
    }

    public var body: some View {
        NeoAlbumCard(
            title: title,
            subtitle: subtitle,
            artworkUrl: artworkUrl,
            badge: isPinned ? "PINNED" : nil,
            accentColor: NeoColor.limeGreen,
            onTap: onTap
        )
    }
}

public struct NeoQueueItem: View {
    @Environment(\.colorScheme) private var colorScheme
    let track: Track
    let isCurrent: Bool
    let onPlay: () -> Void
    let onRemove: () -> Void

    public init(track: Track, isCurrent: Bool, onPlay: @escaping () -> Void, onRemove: @escaping () -> Void) {
        self.track = track
        self.isCurrent = isCurrent
        self.onPlay = onPlay
        self.onRemove = onRemove
    }

    public var body: some View {
        HStack(spacing: 10) {
            NeoArtworkView(urlString: track.artworkUrl, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(NeoFont.body(13, weight: .semibold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                    .lineLimit(1)
                Text(track.artist)
                    .font(NeoFont.body(11, weight: .medium))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
                    .lineLimit(1)
            }
            Spacer()
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove from queue")
        }
        .padding(8)
        .neoSurface(borderWidth: 1, shadowOffset: 2, background: isCurrent ? NeoColor.electricYellow : nil, cornerRadius: 12)
        .contentShape(Rectangle())
        .onTapGesture(perform: onPlay)
    }
}

public struct NeoPlayerControls: View {
    let isPlaying: Bool
    let isShuffle: Bool
    let repeatMode: RepeatMode
    let onPrevious: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void
    let onToggleShuffle: () -> Void
    let onCycleRepeat: () -> Void

    public init(
        isPlaying: Bool,
        isShuffle: Bool,
        repeatMode: RepeatMode,
        onPrevious: @escaping () -> Void,
        onPlayPause: @escaping () -> Void,
        onNext: @escaping () -> Void,
        onToggleShuffle: @escaping () -> Void,
        onCycleRepeat: @escaping () -> Void
    ) {
        self.isPlaying = isPlaying
        self.isShuffle = isShuffle
        self.repeatMode = repeatMode
        self.onPrevious = onPrevious
        self.onPlayPause = onPlayPause
        self.onNext = onNext
        self.onToggleShuffle = onToggleShuffle
        self.onCycleRepeat = onCycleRepeat
    }

    public var body: some View {
        HStack(spacing: 10) {
            NeoIconButton(
                icon: "shuffle",
                size: 30,
                color: NeoColor.white,
                isSelected: isShuffle,
                accessibilityLabel: "Shuffle",
                action: onToggleShuffle
            )
            NeoIconButton(
                icon: "backward.fill",
                size: 34,
                color: NeoColor.white,
                accessibilityLabel: "Previous track",
                action: onPrevious
            )
            NeoIconButton(
                icon: isPlaying ? "pause.fill" : "play.fill",
                size: 42,
                color: NeoColor.electricYellow,
                accessibilityLabel: isPlaying ? "Pause" : "Play",
                action: onPlayPause
            )
            NeoIconButton(
                icon: "forward.fill",
                size: 34,
                color: NeoColor.white,
                accessibilityLabel: "Next track",
                action: onNext
            )
            NeoIconButton(
                icon: repeatMode == .one ? "repeat.1" : "repeat",
                size: 30,
                color: NeoColor.white,
                isSelected: repeatMode != .none,
                accessibilityLabel: "Repeat",
                action: onCycleRepeat
            )
        }
    }
}
