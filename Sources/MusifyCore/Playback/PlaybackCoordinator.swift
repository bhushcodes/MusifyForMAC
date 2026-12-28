import Foundation
import Combine

@MainActor
public final class PlaybackCoordinator: ObservableObject {
    @Published public private(set) var queue: [Track] = []
    @Published public private(set) var currentIndex: Int?
    @Published public private(set) var currentTrack: Track?
    @Published public private(set) var isShuffle: Bool = false
    @Published public private(set) var repeatMode: RepeatMode = .none
    @Published public private(set) var favoriteIds: Set<String> = []
    @Published public private(set) var currentLyrics: LyricsResult?
    @Published public private(set) var sleepTimerRemainingSeconds: Int?
    @Published public var sponsorBlockEnabled: Bool = false
    @Published public var audioQuality: AudioQuality = .high
    @Published public var offlineMode: Bool = false
    @Published public var lastErrorMessage: String?

    public let audioEngine: AudioEngine
    private let providerManager: ProviderManager
    private let downloadManager: DownloadManager
    private let trackRepo: TrackRepository
    private let playlistRepo: PlaylistRepository
    private let settingsRepo: SettingsRepository
    private let sponsorBlock: SponsorBlockService
    private let statsService: ListeningStatsService
    private let lyricsService: LyricsService
    private let nowPlayingService: NowPlayingService

    private var activeSponsorSegments: [SponsorSegment] = []
    private var lastSkippedSegmentEnd: TimeInterval = -1
    private var sleepTimerTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    public init(
        audioEngine: AudioEngine,
        providerManager: ProviderManager,
        downloadManager: DownloadManager,
        trackRepo: TrackRepository,
        playlistRepo: PlaylistRepository,
        settingsRepo: SettingsRepository,
        sponsorBlock: SponsorBlockService,
        statsService: ListeningStatsService,
        lyricsService: LyricsService,
        nowPlayingService: NowPlayingService
    ) {
        self.audioEngine = audioEngine
        self.providerManager = providerManager
        self.downloadManager = downloadManager
        self.trackRepo = trackRepo
        self.playlistRepo = playlistRepo
        self.settingsRepo = settingsRepo
        self.sponsorBlock = sponsorBlock
        self.statsService = statsService
        self.lyricsService = lyricsService
        self.nowPlayingService = nowPlayingService

        setupBindings()
    }

    private func setupBindings() {
        audioEngine.onTrackFinished = { [weak self] in
            self?.handleTrackFinished()
        }

        audioEngine.$currentTime
            .sink { [weak self] time in
                guard let self else { return }
                self.checkSponsorBlockSkip(at: time)
                self.nowPlayingService.updateNowPlaying(
                    track: self.currentTrack,
                    isPlaying: self.audioEngine.state == .playing,
                    currentTime: time,
                    duration: self.audioEngine.duration
                )
            }
            .store(in: &cancellables)

        audioEngine.$state
            .sink { [weak self] state in
                guard let self else { return }
                switch state {
                case .playing: self.statsService.resumeTracking()
                case .paused, .idle: self.statsService.pauseTracking()
                case .error(let msg):
                    self.statsService.pauseTracking()
                    self.lastErrorMessage = msg
                case .loading: break
                }
                self.nowPlayingService.updateNowPlaying(
                    track: self.currentTrack,
                    isPlaying: state == .playing,
                    currentTime: self.audioEngine.currentTime,
                    duration: self.audioEngine.duration
                )
            }
            .store(in: &cancellables)

        nowPlayingService.configureRemoteCommands()
        nowPlayingService.onPlay = { [weak self] in self?.audioEngine.resume() }
        nowPlayingService.onPause = { [weak self] in self?.audioEngine.pause() }
        nowPlayingService.onTogglePlayPause = { [weak self] in self?.togglePlayPause() }
        nowPlayingService.onNext = { [weak self] in self?.next() }
        nowPlayingService.onPrevious = { [weak self] in self?.previous() }
        nowPlayingService.onSeek = { [weak self] time in self?.seek(to: time) }
    }

    public func restoreState() async {
        do {
            isShuffle = try await settingsRepo.get("shuffleEnabled", default: false)
            let repRaw = try await settingsRepo.get("repeatMode", default: 0)
            repeatMode = RepeatMode(rawValue: repRaw) ?? .none
            sponsorBlockEnabled = try await settingsRepo.get("sponsorBlockSupport", default: false)
            let qRaw = try await settingsRepo.get("audioQuality", default: "high")
            audioQuality = AudioQuality(rawValue: qRaw) ?? .high
            offlineMode = try await settingsRepo.get("offlineMode", default: false)
            audioEngine.volume = try await settingsRepo.get("defaultVolume", default: 0.85)

            let favs = try await trackRepo.fetchFavorites()
            favoriteIds = Set(favs.map(\.id))

            let saved = try await trackRepo.loadQueue()
            queue = saved.tracks
            currentIndex = saved.currentIndex
            if let idx = currentIndex, idx < queue.count {
                currentTrack = queue[idx]
            }
        } catch {
            await AppLogger.shared.log("Failed to restore playback state: \(error)", level: .error, category: "Playback")
        }
    }

    public func play(track: Track, inQueue newQueue: [Track]? = nil) {
        if let newQueue, !newQueue.isEmpty {
            queue = newQueue
            currentIndex = newQueue.firstIndex(where: { $0.id == track.id }) ?? 0
        } else if let existingIdx = queue.firstIndex(where: { $0.id == track.id }) {
            currentIndex = existingIdx
        } else {
            queue.append(track)
            currentIndex = queue.count - 1
        }
        startCurrentTrack()
        persistQueue()
    }

    public func playAll(_ tracks: [Track], shuffled: Bool = false) {
        guard !tracks.isEmpty else { return }
        var list = tracks
        if shuffled {
            list.shuffle()
            isShuffle = true
        }
        queue = list
        currentIndex = 0
        startCurrentTrack()
        persistQueue()
    }

    public func addToQueue(_ track: Track) {
        queue.append(track)
        if currentIndex == nil {
            currentIndex = 0
            startCurrentTrack()
        }
        persistQueue()
    }

    public func playNext(_ track: Track) {
        if let idx = currentIndex, idx + 1 <= queue.count {
            queue.insert(track, at: idx + 1)
        } else {
            queue.append(track)
            if currentIndex == nil {
                currentIndex = 0
                startCurrentTrack()
            }
        }
        persistQueue()
    }

    public func removeFromQueue(at index: Int) {
        guard index >= 0 && index < queue.count else { return }
        let removingCurrent = (index == currentIndex)
        queue.remove(at: index)
        if queue.isEmpty {
            currentIndex = nil
            currentTrack = nil
            audioEngine.stop()
        } else if removingCurrent {
            currentIndex = min(index, queue.count - 1)
            startCurrentTrack()
        } else if let curr = currentIndex, index < curr {
            currentIndex = curr - 1
        }
        persistQueue()
    }

    public func moveQueueItem(from source: IndexSet, to destination: Int) {
        let currentId = currentTrack?.id
        queue.move(fromOffsets: source, toOffset: destination)
        if let currentId {
            currentIndex = queue.firstIndex(where: { $0.id == currentId })
        }
        persistQueue()
    }

    public func clearQueue() {
        queue.removeAll()
        currentIndex = nil
        currentTrack = nil
        audioEngine.stop()
        persistQueue()
    }

    public func saveQueueAsPlaylist(title: String) async {
        guard !queue.isEmpty else { return }
        let pl = Playlist(title: title, sourceType: .custom)
        try? await playlistRepo.savePlaylist(pl)
        try? await playlistRepo.replaceTracks(queue, inPlaylist: pl.id)
    }

    public func togglePlayPause() {
        switch audioEngine.state {
        case .playing: audioEngine.pause()
        case .paused: audioEngine.resume()
        case .idle, .error:
            if currentTrack != nil {
                startCurrentTrack()
            }
        case .loading: break
        }
    }

    public func seek(to seconds: TimeInterval) {
        audioEngine.seek(to: seconds)
    }

    public func next() {
        guard !queue.isEmpty else { return }
        if isShuffle && queue.count > 1 {
            let candidates = queue.indices.filter { $0 != currentIndex }
            currentIndex = candidates.randomElement()
        } else if let idx = currentIndex {
            if idx + 1 < queue.count {
                currentIndex = idx + 1
            } else if repeatMode == .all {
                currentIndex = 0
            } else {
                audioEngine.stop()
                return
            }
        } else {
            currentIndex = 0
        }
        startCurrentTrack()
        persistQueue()
    }

    public func previous() {
        guard !queue.isEmpty else { return }
        if audioEngine.currentTime > 3.0 {
            audioEngine.seek(to: 0)
            return
        }
        if let idx = currentIndex {
            if idx > 0 {
                currentIndex = idx - 1
            } else if repeatMode == .all {
                currentIndex = queue.count - 1
            } else {
                audioEngine.seek(to: 0)
                return
            }
        } else {
            currentIndex = 0
        }
        startCurrentTrack()
        persistQueue()
    }

    public func toggleShuffle() {
        isShuffle.toggle()
        Task { try? await settingsRepo.set("shuffleEnabled", value: isShuffle) }
    }

    public func cycleRepeatMode() {
        let nextRaw = (repeatMode.rawValue + 1) % RepeatMode.allCases.count
        repeatMode = RepeatMode(rawValue: nextRaw) ?? .none
        Task { try? await settingsRepo.set("repeatMode", value: repeatMode.rawValue) }
    }

    public func toggleFavorite(_ track: Track) {
        let newState = !favoriteIds.contains(track.id)
        if newState {
            favoriteIds.insert(track.id)
        } else {
            favoriteIds.remove(track.id)
        }
        Task {
            try? await trackRepo.setFavorite(track: track, isFavorite: newState)
        }
    }

    public func setSleepTimer(minutes: Int?) {
        sleepTimerTask?.cancel()
        guard let minutes, minutes > 0 else {
            sleepTimerRemainingSeconds = nil
            return
        }
        sleepTimerRemainingSeconds = minutes * 60
        sleepTimerTask = Task { [weak self] in
            while let self, let rem = self.sleepTimerRemainingSeconds, rem > 0 {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                self.sleepTimerRemainingSeconds = rem - 1
            }
            if !Task.isCancelled {
                self?.audioEngine.pause()
                self?.sleepTimerRemainingSeconds = nil
            }
        }
    }

    private func handleTrackFinished() {
        if repeatMode == .one {
            audioEngine.seek(to: 0)
            audioEngine.resume()
            return
        }
        next()
    }

    private func startCurrentTrack() {
        guard let idx = currentIndex, idx >= 0 && idx < queue.count else { return }
        let track = queue[idx]
        currentTrack = track
        activeSponsorSegments = []
        lastSkippedSegmentEnd = -1
        currentLyrics = nil

        statsService.beginTracking(track: track)

        Task {
            try? await trackRepo.upsert(track)
        }

        // Load lyrics asynchronously
        Task { [weak self] in
            guard let self else { return }
            let fetched = await self.lyricsService.fetchLyrics(for: track)
            if self.currentTrack?.id == track.id {
                self.currentLyrics = fetched
            }
        }

        // Load SponsorBlock segments if enabled
        if sponsorBlockEnabled, let ytid = track.ytid {
            Task { [weak self] in
                guard let self else { return }
                let segs = await self.sponsorBlock.fetchSkipSegments(videoID: ytid)
                if self.currentTrack?.id == track.id {
                    self.activeSponsorSegments = segs
                }
            }
        }

        // 1. Offline downloaded file
        if let offlineURL = downloadManager.localFileURL(for: track.id) {
            audioEngine.loadAndPlay(url: offlineURL, isLive: false)
            return
        }

        // 2. Local file
        if track.isLocal, let path = track.localPath {
            let url = URL(fileURLWithPath: path)
            if let bookmark = track.bookmarkData {
                var stale = false
                if let resolved = try? URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &stale) {
                    _ = resolved.startAccessingSecurityScopedResource()
                    audioEngine.loadAndPlay(url: resolved, isLive: false)
                    return
                }
            }
            audioEngine.loadAndPlay(url: url, isLive: false)
            return
        }

        // 3. Radio stream
        if track.sourceType == .radio, let streamStr = track.localPath, let url = URL(string: streamStr) {
            audioEngine.loadAndPlay(url: url, isLive: true)
            return
        }

        // 4. Online stream resolution
        if offlineMode {
            return
        }

        Task { [weak self] in
            guard let self else { return }
            do {
                guard let ytProvider = self.providerManager.provider(for: "youtube") else {
                    throw ProviderError.unsupportedOperation
                }
                let resolved = try await ytProvider.resolveStream(for: track, quality: self.audioQuality)
                if self.currentTrack?.id == track.id {
                    self.audioEngine.loadAndPlay(url: resolved.url, headers: resolved.headers, isLive: track.isLive)
                }
            } catch {
                self.lastErrorMessage = "Cannot play \(track.title): \(error.localizedDescription)"
                await AppLogger.shared.log("Playback stream error for \(track.title): \(error)", level: .error, category: "Playback")
            }
        }
    }

    private func checkSponsorBlockSkip(at time: TimeInterval) {
        guard sponsorBlockEnabled, !activeSponsorSegments.isEmpty else { return }
        for seg in activeSponsorSegments {
            if time >= seg.startTime && time < seg.endTime - 0.5 && seg.endTime != lastSkippedSegmentEnd {
                lastSkippedSegmentEnd = seg.endTime
                audioEngine.seek(to: seg.endTime)
                break
            }
        }
    }

    private func persistQueue() {
        let snapshot = queue
        let idx = currentIndex
        Task {
            try? await trackRepo.saveQueue(snapshot, currentIndex: idx)
        }
    }
}
