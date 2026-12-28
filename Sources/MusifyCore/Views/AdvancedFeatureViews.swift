import SwiftUI
import UniformTypeIdentifiers

public struct DownloadsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("DOWNLOADS")
                        .font(NeoFont.display(26, weight: .bold))
                    Text("\(container.downloadManager.downloads.count) items • \(TimeFormatter.formatBytes(container.downloadManager.totalStorageBytes)) used")
                        .font(NeoFont.mono(12, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                Spacer()
                if !container.downloadManager.downloads.isEmpty {
                    NeoButton("Clear All", icon: "trash", color: NeoColor.coral) {
                        Task { await container.downloadManager.clearAllDownloads() }
                    }
                }
            }

            if container.downloadManager.downloads.isEmpty {
                NeoEmptyState(icon: "arrow.down.circle", title: "No Downloads Yet", message: "Download tracks or playlists for offline playback.")
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(container.downloadManager.downloads) { record in
                            let track = container.downloadManager.tracksById[record.trackId]
                            HStack(spacing: 12) {
                                NeoArtworkView(urlString: track?.artworkUrl, size: 44)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(track?.title ?? record.trackId)
                                        .font(NeoFont.body(14, weight: .bold))
                                    HStack(spacing: 8) {
                                        Text(record.status.rawValue.uppercased())
                                            .font(NeoFont.technical(10, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(record.status == .completed ? NeoColor.limeGreen : (record.status == .failed ? NeoColor.coral : NeoColor.electricYellow))
                                            .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                                        if record.fileSizeBytes > 0 {
                                            Text(TimeFormatter.formatBytes(record.fileSizeBytes))
                                                .font(NeoFont.mono(11, weight: .medium))
                                        }
                                    }
                                    if record.status == .downloading {
                                        NeoProgressBar(progress: record.progress, color: NeoColor.electricYellow, height: 8)
                                    }
                                }
                                Spacer()
                                if record.status == .completed, let track {
                                    NeoIconButton(icon: "play.fill", size: 32, color: NeoColor.electricYellow, accessibilityLabel: "Play offline") {
                                        container.playback.play(track: track)
                                    }
                                } else if record.status == .downloading {
                                    NeoIconButton(icon: "xmark", size: 32, color: NeoColor.coral, accessibilityLabel: "Cancel") {
                                        container.downloadManager.cancelDownload(trackId: record.trackId)
                                    }
                                } else if record.status == .failed || record.status == .cancelled {
                                    NeoIconButton(icon: "arrow.clockwise", size: 32, color: NeoColor.skyBlue, accessibilityLabel: "Retry") {
                                        container.downloadManager.retryDownload(trackId: record.trackId)
                                    }
                                }
                                NeoIconButton(icon: "trash", size: 32, color: NeoColor.white, accessibilityLabel: "Delete") {
                                    Task { await container.downloadManager.deleteDownload(trackId: record.trackId) }
                                }
                            }
                            .padding(10)
                            .neoSurface(borderWidth: 2, shadowOffset: 3)
                        }
                    }
                }
            }
        }
        .padding(24)
        .background(NeoColor.background(colorScheme))
    }
}

public struct RadioView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    @State private var searchText = ""
    @State private var selectedGenre = "All"

    public init() {}

    private var genres: [String] {
        let all = Set(container.radioService.stations.map(\.genre))
        return ["All"] + all.sorted()
    }

    private var filteredStations: [RadioStation] {
        container.radioService.stations.filter { station in
            let matchesGenre = selectedGenre == "All" || station.genre == selectedGenre
            let matchesSearch = searchText.isEmpty ||
                station.name.localizedCaseInsensitiveContains(searchText) ||
                station.genre.localizedCaseInsensitiveContains(searchText)
            return matchesGenre && matchesSearch
        }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("INTERNET RADIO")
                        .font(NeoFont.display(26, weight: .bold))
                    Spacer()
                    NeoButton("Search Directory", icon: "globe", color: NeoColor.skyBlue) {
                        Task { await container.radioService.searchDirectory(query: searchText) }
                    }
                }

                NeoSearchField("Search stations or genres...", text: $searchText)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(genres, id: \.self) { genre in
                            NeoButton(genre, color: selectedGenre == genre ? NeoColor.electricYellow : NeoColor.white) {
                                selectedGenre = genre
                            }
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                    ForEach(filteredStations) { station in
                        NeoCard(borderWidth: 2, shadowOffset: 4, padding: 12) {
                            HStack(spacing: 12) {
                                NeoArtworkView(urlString: station.imageUrl, fallbackIcon: "antenna.radiowaves.left.and.right", accentColor: NeoColor.coral, size: 54)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(station.name)
                                        .font(NeoFont.heading(14, weight: .bold))
                                        .lineLimit(1)
                                    Text("\(station.genre) \(station.country.map { "• \($0)" } ?? "")")
                                        .font(NeoFont.mono(11, weight: .medium))
                                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                                        .lineLimit(1)
                                }
                                Spacer()
                                NeoIconButton(
                                    icon: station.isLiked ? "heart.fill" : "heart",
                                    size: 28,
                                    color: station.isLiked ? NeoColor.coral : NeoColor.white,
                                    accessibilityLabel: "Favorite station"
                                ) {
                                    Task { await container.radioService.toggleLike(station) }
                                }
                                NeoIconButton(icon: "play.fill", size: 32, color: NeoColor.electricYellow, accessibilityLabel: "Play station") {
                                    container.playback.play(track: station.toTrack())
                                    Task { await container.radioService.markPlayed(station) }
                                }
                            }
                        }
                    }
                }

                if !container.radioService.directoryStations.isEmpty {
                    Text("RADIO BROWSER DIRECTORY")
                        .font(NeoFont.heading(16, weight: .bold))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                        ForEach(container.radioService.directoryStations) { station in
                            NeoCard(borderWidth: 2, shadowOffset: 4, padding: 12) {
                                HStack(spacing: 10) {
                                    NeoArtworkView(urlString: station.imageUrl, fallbackIcon: "antenna.radiowaves.left.and.right", accentColor: NeoColor.skyBlue, size: 46)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(station.name).font(NeoFont.heading(13, weight: .bold)).lineLimit(1)
                                        Text(station.genre).font(NeoFont.mono(11, weight: .medium)).lineLimit(1)
                                    }
                                    Spacer()
                                    NeoIconButton(icon: "play.fill", size: 30, color: NeoColor.limeGreen, accessibilityLabel: "Play station") {
                                        container.playback.play(track: station.toTrack())
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
    }
}

public struct EqualizerView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var eq: EqualizerService

    @State private var customPresetName = ""

    public init(eq: EqualizerService) {
        self.eq = eq
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("10-BAND EQUALIZER")
                        .font(NeoFont.display(26, weight: .bold))
                    Spacer()
                    NeoToggle("Enable EQ", isOn: Binding(get: { eq.isEnabled }, set: { eq.setEnabled($0) }), activeColor: NeoColor.limeGreen)
                    NeoButton("Reset", icon: "arrow.counterclockwise", color: NeoColor.coral) {
                        eq.reset()
                    }
                }

                // Presets
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(eq.presets) { preset in
                            NeoButton(
                                preset.name,
                                color: eq.activePresetId == preset.id ? NeoColor.electricYellow : NeoColor.white
                            ) {
                                eq.applyPreset(preset)
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }

                // 10 Bands
                NeoCard(borderWidth: 3, shadowOffset: 6, padding: 18) {
                    VStack(spacing: 12) {
                        ForEach(0..<10, id: \.self) { index in
                            let freq = Int(EqualizerPreset.standardFrequenciesHz[index])
                            let freqLabel = freq >= 1000 ? "\(freq / 1000)kHz" : "\(freq)Hz"
                            HStack(spacing: 12) {
                                Text(freqLabel)
                                    .font(NeoFont.mono(12, weight: .bold))
                                    .frame(width: 56, alignment: .leading)
                                NeoSlider(
                                    value: Binding(
                                        get: { eq.bandGains[index] },
                                        set: { eq.setBandGain(index: index, gain: $0) }
                                    ),
                                    in: -12...12,
                                    accentColor: NeoColor.electricYellow
                                )
                                Text(String(format: "%+.1f dB", eq.bandGains[index]))
                                    .font(NeoFont.mono(12, weight: .bold))
                                    .frame(width: 72, alignment: .trailing)
                            }
                        }

                        Divider()

                        HStack(spacing: 12) {
                            Text("BASS BOOST")
                                .font(NeoFont.technical(12, weight: .bold))
                                .frame(width: 90, alignment: .leading)
                            NeoSlider(
                                value: Binding(get: { eq.bassBoostDb }, set: { eq.setBassBoost($0) }),
                                in: 0...12,
                                accentColor: NeoColor.coral
                            )
                            Text(String(format: "+%.1f dB", eq.bassBoostDb))
                                .font(NeoFont.mono(12, weight: .bold))
                                .frame(width: 72, alignment: .trailing)
                        }
                    }
                }

                HStack {
                    NeoTextField("Save custom preset name...", text: $customPresetName)
                        .frame(maxWidth: 260)
                    NeoButton("Save Preset", icon: "square.and.arrow.down", color: NeoColor.skyBlue) {
                        let name = customPresetName
                        customPresetName = ""
                        Task { await eq.saveCustomPreset(name: name) }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
    }
}

public struct ListeningRecapView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var stats: ListeningStatsService

    @State private var showWrapped = false

    public init(stats: ListeningStatsService) {
        self.stats = stats
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("LISTENING RECAP")
                        .font(NeoFont.display(26, weight: .bold))
                    Spacer()
                    NeoButton("View Wrapped", icon: "sparkles", color: NeoColor.electricYellow) {
                        showWrapped = true
                    }
                    NeoButton("Clear History", icon: "trash", color: NeoColor.coral) {
                        Task { await stats.clearHistory() }
                    }
                }

                HStack(spacing: 14) {
                    statBox("TOTAL TIME", value: "\(stats.totalMinutesAllTime) min", color: NeoColor.limeGreen)
                    statBox("QUALIFIED PLAYS", value: "\(stats.totalPlaysAllTime)", color: NeoColor.skyBlue)
                    statBox("TOP ARTISTS", value: "\(stats.topArtists.count)", color: NeoColor.lavender)
                }

                if !stats.topArtists.isEmpty {
                    Text("TOP ARTISTS").font(NeoFont.heading(16, weight: .bold))
                    VStack(spacing: 8) {
                        ForEach(stats.topArtists.prefix(8)) { item in
                            HStack {
                                Text(item.artist).font(NeoFont.body(14, weight: .bold))
                                Spacer()
                                Text("\(item.playCount) plays • \(TimeFormatter.formatMinutes(item.totalListenedSeconds))")
                                    .font(NeoFont.mono(12, weight: .medium))
                            }
                            .padding(10)
                            .neoSurface(borderWidth: 2, shadowOffset: 2)
                        }
                    }
                }

                if !stats.genreDistribution.isEmpty {
                    Text("GENRE DISTRIBUTION").font(NeoFont.heading(16, weight: .bold))
                    let maxCount = max(1, stats.genreDistribution.first?.count ?? 1)
                    VStack(spacing: 8) {
                        ForEach(stats.genreDistribution) { g in
                            HStack {
                                Text(g.genre).font(NeoFont.body(13, weight: .bold)).frame(width: 120, alignment: .leading)
                                NeoProgressBar(progress: Double(g.count) / Double(maxCount), color: NeoColor.coral, height: 14)
                                Text("\(g.count)").font(NeoFont.mono(12, weight: .bold)).frame(width: 40, alignment: .trailing)
                            }
                        }
                    }
                }

                Text("TIME MACHINE").font(NeoFont.heading(16, weight: .bold))
                if stats.monthlyRecaps.isEmpty {
                    NeoEmptyState(icon: "chart.bar", title: "No Listening Stats Yet", message: "Play tracks for at least 30 seconds to build your monthly Time Machine and Wrapped recaps.")
                        .frame(height: 220)
                } else {
                    ForEach(stats.monthlyRecaps) { month in
                        NeoCard(backgroundColor: NeoColor.surface(colorScheme), borderWidth: 2, shadowOffset: 4, padding: 16) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(month.displayTitle).font(NeoFont.heading(16, weight: .bold))
                                    Spacer()
                                    Text("\(month.totalMinutes) min")
                                        .font(NeoFont.mono(12, weight: .bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(NeoColor.electricYellow)
                                        .foregroundStyle(NeoColor.black)
                                        .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                                }
                                ForEach(month.topTracks.prefix(5)) { item in
                                    HStack {
                                        Text("\(item.track.title) — \(item.track.artist)")
                                            .font(NeoFont.body(13, weight: .medium))
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(item.playCount) plays")
                                            .font(NeoFont.mono(11, weight: .bold))
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .sheet(isPresented: $showWrapped) {
            let year = Calendar.current.component(.year, from: Date())
            let summary = stats.buildWrappedSummary(for: year)
            NeoDialog(title: "Musify Wrapped \(summary.year)", accentColor: NeoColor.lavender, onClose: { showWrapped = false }) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Total Listening Time: \(summary.totalMinutes) minutes")
                        .font(NeoFont.heading(16, weight: .bold))
                    Text("Tracks Played: \(summary.totalTracksPlayed) • Style: \(summary.repeatLevel.rawValue)")
                        .font(NeoFont.mono(12, weight: .medium))
                    if let topSong = summary.topSongs.first {
                        Text("Top Song: \(topSong.track.title) by \(topSong.track.artist) (\(topSong.playCount) plays)")
                            .font(NeoFont.body(14, weight: .bold))
                    }
                    if let topArtist = summary.topArtists.first {
                        Text("Top Artist: \(topArtist.artist) (\(topArtist.playCount) plays)")
                            .font(NeoFont.body(14, weight: .bold))
                    }
                    if let topMonth = summary.topMonth {
                        Text("Peak Month: \(topMonth.displayTitle) (\(topMonth.totalMinutes) min)")
                            .font(NeoFont.body(13, weight: .medium))
                    }
                }
            }
            .padding(20)
        }
    }

    private func statBox(_ label: String, value: String, color: Color) -> some View {
        NeoCard(backgroundColor: color, borderWidth: 2, shadowOffset: 4, padding: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(NeoFont.technical(10, weight: .bold)).foregroundStyle(NeoColor.black)
                Text(value).font(NeoFont.display(22, weight: .bold)).foregroundStyle(NeoColor.black)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

public struct LyricsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var playback: PlaybackCoordinator
    @ObservedObject var audioEngine: AudioEngine

    @State private var isEditing = false
    @State private var draftLyrics = ""

    public init(playback: PlaybackCoordinator, audioEngine: AudioEngine) {
        self.playback = playback
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("LYRICS")
                    .font(NeoFont.heading(18, weight: .bold))
                if let provider = playback.currentLyrics?.provider {
                    Text(provider.uppercased())
                        .font(NeoFont.technical(10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(NeoColor.skyBlue)
                        .foregroundStyle(NeoColor.black)
                        .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                }
                Spacer()
                if playback.currentTrack != nil {
                    NeoButton(isEditing ? "Save" : "Edit", color: isEditing ? NeoColor.limeGreen : NeoColor.white) {
                        if isEditing, let track = playback.currentTrack {
                            Task {
                                await container.lyricsService.saveManualLyrics(for: track, text: draftLyrics)
                                isEditing = false
                            }
                        } else {
                            draftLyrics = playback.currentLyrics?.plainText ?? ""
                            isEditing = true
                        }
                    }
                }
            }

            if isEditing {
                TextEditor(text: $draftLyrics)
                    .font(NeoFont.mono(13, weight: .medium))
                    .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 2))
            } else if let lyrics = playback.currentLyrics {
                if lyrics.isSynced {
                    let currentMs = Int(audioEngine.currentTime * 1000)
                    let activeIndex = lyrics.syncedLines.lastIndex(where: { $0.timestampMs <= currentMs })
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(lyrics.syncedLines.enumerated()), id: \.element.id) { idx, line in
                                    let isCurrent = idx == activeIndex
                                    Text(line.text)
                                        .font(NeoFont.heading(isCurrent ? 18 : 15, weight: isCurrent ? .bold : .medium))
                                        .foregroundStyle(isCurrent ? NeoColor.black : NeoColor.textSecondary(colorScheme))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(isCurrent ? NeoColor.electricYellow : Color.clear)
                                        .id(line.id)
                                        .onTapGesture {
                                            playback.seek(to: TimeInterval(line.timestampMs) / 1000.0)
                                        }
                                }
                            }
                        }
                        .onChange(of: activeIndex) { newIdx in
                            if let newIdx, newIdx < lyrics.syncedLines.count {
                                withAnimation {
                                    proxy.scrollTo(lyrics.syncedLines[newIdx].id, anchor: .center)
                                }
                            }
                        }
                    }
                } else {
                    ScrollView {
                        Text(lyrics.plainText)
                            .font(NeoFont.body(14, weight: .medium))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                NeoEmptyState(icon: "quote.bubble", title: "No Lyrics Available", message: "Play a track to fetch synced or plain lyrics, or click Edit to add your own.")
            }
        }
        .padding(18)
        .background(NeoColor.background(colorScheme))
    }
}

public struct SpotifyImportView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    @State private var playlistURL = ""
    @State private var playlistName = ""
    @State private var csvText = ""
    @State private var report: SpotifyImportReport?
    @State private var errorMessage: String?

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("SYNC & COPY PLAYLIST")
                    .font(NeoFont.display(26, weight: .bold))

                // 1. Direct URL Sync (Spotify & Apple Music)
                NeoCard(backgroundColor: NeoColor.electricYellow, borderWidth: 3, shadowOffset: 6, padding: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            NeoBadge("SPOTIFY", color: NeoColor.limeGreen)
                            NeoBadge("APPLE MUSIC", color: NeoColor.coral)
                        }
                        Text("Paste a public Spotify or Apple Music playlist URL to copy its tracks, artwork, and title into Musify — and keep it synced anytime.")
                            .font(NeoFont.body(13, weight: .semibold))
                            .foregroundStyle(NeoColor.black)

                        NeoTextField("https://open.spotify.com/playlist/... or https://music.apple.com/.../playlist/...", text: $playlistURL)
                        NeoTextField("Custom Playlist Name (optional — defaults to original)", text: $playlistName)

                        HStack {
                            NeoButton("Copy & Create Playlist", icon: "arrow.triangle.2.circlepath", color: NeoColor.limeGreen) {
                                errorMessage = nil
                                report = nil
                                Task {
                                    do {
                                        let custom = playlistName.trimmingCharacters(in: .whitespacesAndNewlines)
                                        let res = try await container.spotifyImportService.importFromURL(
                                            playlistURL,
                                            customName: custom.isEmpty ? nil : custom
                                        )
                                        report = res
                                        container.showToast("Created '\(res.playlist.title)' (\(res.matchedCount) tracks)")
                                    } catch {
                                        errorMessage = error.localizedDescription
                                    }
                                }
                            }
                            .disabled(playlistURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || container.spotifyImportService.isImporting)
                        }
                    }
                }

                if let errorMessage {
                    NeoNotification(message: errorMessage, kind: .error) {
                        self.errorMessage = nil
                    }
                }

                if container.spotifyImportService.isImporting {
                    NeoCard(backgroundColor: NeoColor.skyBlue.opacity(0.35), borderWidth: 2, shadowOffset: 4, padding: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(container.spotifyImportService.statusMessage)
                                .font(NeoFont.mono(12, weight: .bold))
                            NeoProgressBar(progress: container.spotifyImportService.progress, color: NeoColor.limeGreen, height: 12)
                        }
                    }
                }

                if let report {
                    NeoCard(backgroundColor: NeoColor.limeGreen.opacity(0.35), borderWidth: 2, shadowOffset: 4, padding: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Created '\(report.playlist.title)': \(report.matchedCount) matched, \(report.unmatchedTracks.count) unmatched.")
                                .font(NeoFont.heading(15, weight: .bold))
                            if !report.unmatchedTracks.isEmpty {
                                Text("Unmatched tracks:")
                                    .font(NeoFont.technical(11, weight: .bold))
                                ForEach(Array(report.unmatchedTracks.enumerated()), id: \.offset) { _, row in
                                    Text("• \(row.title) — \(row.artist)")
                                        .font(NeoFont.mono(11, weight: .medium))
                                }
                            }
                        }
                    }
                }

                // 2. CSV Import Fallback
                NeoCard(borderWidth: 2, shadowOffset: 4, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("OR IMPORT FROM CSV")
                            .font(NeoFont.technical(12, weight: .bold))
                        HStack {
                            NeoButton("Choose .csv File", icon: "doc", color: NeoColor.white) {
                                let panel = NSOpenPanel()
                                panel.allowedContentTypes = [.commaSeparatedText, .plainText]
                                if panel.runModal() == .OK, let url = panel.url, let text = try? String(contentsOf: url) {
                                    csvText = text
                                    if playlistName.isEmpty {
                                        playlistName = url.deletingPathExtension().lastPathComponent
                                    }
                                }
                            }
                            NeoButton("Import CSV", icon: "square.and.arrow.down", color: NeoColor.skyBlue) {
                                Task {
                                    report = await container.spotifyImportService.importCSV(csvText, playlistName: playlistName)
                                }
                            }
                            .disabled(csvText.isEmpty || container.spotifyImportService.isImporting)
                        }

                        TextEditor(text: $csvText)
                            .font(NeoFont.mono(12, weight: .medium))
                            .frame(height: 140)
                            .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 2))
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
    }
}

public struct LocalSyncView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer
    @ObservedObject var sync: LocalSyncService

    @State private var pinInput = ""
    @State private var pairingTarget: DiscoveredSyncDevice?

    public init(sync: LocalSyncService) {
        self.sync = sync
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("LOCAL NETWORK SYNC")
                        .font(NeoFont.display(26, weight: .bold))
                    Spacer()
                    NeoToggle("Enable Sync", isOn: Binding(get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                }

                NeoCard(borderWidth: 2, shadowOffset: 4, padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        NeoToggle("Automatic Background Sync", isOn: Binding(get: { sync.isAutomatic }, set: { sync.setAutomatic($0) }), activeColor: NeoColor.skyBlue)
                        Text("SYNC CATEGORIES").font(NeoFont.technical(11, weight: .bold))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180))], spacing: 8) {
                            ForEach(SyncCategory.allCases, id: \.self) { cat in
                                NeoToggle(
                                    cat.displayName,
                                    isOn: Binding(
                                        get: { sync.enabledCategories.contains(cat) },
                                        set: { _ in sync.toggleCategory(cat) }
                                    ),
                                    activeColor: NeoColor.electricYellow
                                )
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    NeoButton("Discover Devices", icon: "dot.radiowaves.left.and.right", color: NeoColor.skyBlue) {
                        sync.discoverPeers()
                    }
                    NeoButton("Generate Pairing PIN", icon: "key.fill", color: NeoColor.electricYellow) {
                        _ = sync.generatePairingPIN()
                    }
                    NeoButton("Sync Now", icon: "arrow.triangle.2.circlepath", color: NeoColor.limeGreen) {
                        Task { await sync.syncNow() }
                    }
                }

                if let pin = sync.activePairingPIN {
                    NeoNotification(message: "Your pairing PIN: \(pin)", kind: .info)
                }

                if let stage = sync.syncStage {
                    NeoNotification(message: "Sync status: \(stage)", kind: .warning)
                }

                if !sync.discoveredDevices.isEmpty {
                    Text("DISCOVERED DEVICES").font(NeoFont.heading(16, weight: .bold))
                    ForEach(sync.discoveredDevices) { dev in
                        HStack {
                            Text("\(dev.name) (\(dev.host):\(dev.port))").font(NeoFont.body(13, weight: .bold))
                            Spacer()
                            NeoButton("Pair", color: NeoColor.limeGreen) {
                                pairingTarget = dev
                            }
                        }
                        .padding(10)
                        .neoSurface(borderWidth: 2, shadowOffset: 2)
                    }
                }

                Text("PAIRED DEVICES").font(NeoFont.heading(16, weight: .bold))
                if sync.pairedPeers.isEmpty {
                    Text("No paired devices yet.")
                        .font(NeoFont.body(13, weight: .medium))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                } else {
                    ForEach(sync.pairedPeers) { peer in
                        HStack {
                            Text(peer.name).font(NeoFont.body(14, weight: .bold))
                            Spacer()
                            NeoButton("Unpair", color: NeoColor.coral) {
                                Task { await sync.unpairPeer(peer) }
                            }
                        }
                        .padding(10)
                        .neoSurface(borderWidth: 2, shadowOffset: 2)
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .sheet(item: $pairingTarget) { target in
            NeoDialog(title: "Pair with \(target.name)", onClose: { pairingTarget = nil }) {
                VStack(alignment: .leading, spacing: 12) {
                    NeoTextField("Enter 6-digit PIN", text: $pinInput)
                    NeoButton("Verify & Pair", color: NeoColor.limeGreen) {
                        Task {
                            _ = await sync.pairWithDevice(target, pin: pinInput)
                            pinInput = ""
                            pairingTarget = nil
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
