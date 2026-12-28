import Foundation
import AVFoundation
import CoreAudio

public enum PlaybackState: Equatable, Sendable {
    case idle
    case loading
    case playing
    case paused
    case error(String)
}

@MainActor
public final class AudioEngine: ObservableObject {
    @Published public private(set) var state: PlaybackState = .idle
    @Published public private(set) var currentTime: TimeInterval = 0
    @Published public private(set) var duration: TimeInterval = 0
    @Published public var volume: Double = 0.85 {
        didSet {
            let clamped = Float(min(1, max(0, volume)))
            avEngine.mainMixerNode.outputVolume = clamped
            avPlayer?.volume = clamped
        }
    }
    public var playbackRate: Float = 1.0 {
        didSet {
            let clamped = min(2.0, max(0.5, playbackRate))
            timePitchNode.rate = clamped
            if isUsingAVPlayer, state == .playing {
                avPlayer?.rate = clamped
            }
        }
    }

    public var onTrackFinished: (@MainActor () -> Void)?

    private let equalizerService: EqualizerService
    private let avEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let timePitchNode = AVAudioUnitTimePitch()

    private var audioFile: AVAudioFile?
    private var fileSampleRate: Double = 44100
    private var fileLengthFrames: AVAudioFramePosition = 0
    private var seekFrameOffset: AVAudioFramePosition = 0
    private var isUsingAVPlayer = false
    private var playbackGeneration: Int = 0

    private var avPlayer: AVPlayer?
    private var avPlayerTimeObserver: Any?
    private var avPlayerEndObserver: NSObjectProtocol?
    private var avPlayerStatusObservation: NSKeyValueObservation?
    private var localProgressTimer: Timer?

    public init(equalizerService: EqualizerService) {
        self.equalizerService = equalizerService
        setupAVAudioEngine()
    }

    private func setupAVAudioEngine() {
        avEngine.attach(playerNode)
        avEngine.attach(equalizerService.eqNode)
        avEngine.attach(timePitchNode)

        avEngine.connect(playerNode, to: equalizerService.eqNode, format: nil)
        avEngine.connect(equalizerService.eqNode, to: timePitchNode, format: nil)
        avEngine.connect(timePitchNode, to: avEngine.mainMixerNode, format: nil)
        avEngine.mainMixerNode.outputVolume = Float(volume)
    }

    public func setOutputDevice(_ deviceID: AudioDeviceID) {
        var devID = deviceID
        let size = UInt32(MemoryLayout<AudioDeviceID>.size)
        if let audioUnit = avEngine.outputNode.audioUnit {
            AudioUnitSetProperty(
                audioUnit,
                kAudioOutputUnitProperty_CurrentDevice,
                kAudioUnitScope_Global,
                0,
                &devID,
                size
            )
        }
    }

    public func loadAndPlay(url: URL, headers: [String: String]? = nil, isLive: Bool = false) {
        stopInternal()
        playbackGeneration += 1
        let gen = playbackGeneration
        state = .loading
        currentTime = 0
        duration = 0

        if url.isFileURL {
            playLocalFile(url: url, generation: gen)
        } else {
            playRemoteStream(url: url, headers: headers, isLive: isLive, generation: gen)
        }
    }

    private func playLocalFile(url: URL, generation: Int) {
        isUsingAVPlayer = false
        do {
            let file = try AVAudioFile(forReading: url)
            self.audioFile = file
            self.fileSampleRate = file.processingFormat.sampleRate
            self.fileLengthFrames = file.length
            self.duration = Double(fileLengthFrames) / max(1, fileSampleRate)
            self.seekFrameOffset = 0

            avEngine.stop()
            avEngine.reset()
            avEngine.disconnectNodeInput(equalizerService.eqNode)
            avEngine.disconnectNodeInput(timePitchNode)
            avEngine.disconnectNodeInput(avEngine.mainMixerNode)

            avEngine.connect(playerNode, to: equalizerService.eqNode, format: file.processingFormat)
            avEngine.connect(equalizerService.eqNode, to: timePitchNode, format: file.processingFormat)
            avEngine.connect(timePitchNode, to: avEngine.mainMixerNode, format: file.processingFormat)

            if !avEngine.isRunning {
                try avEngine.start()
            }

            scheduleLocalFile(fromFrame: 0, generation: generation)
            playerNode.play()
            state = .playing
            startLocalProgressTimer()
        } catch {
            state = .error("Cannot play local file: \(error.localizedDescription)")
        }
    }

    private func scheduleLocalFile(fromFrame startFrame: AVAudioFramePosition, generation: Int) {
        guard let file = audioFile else { return }
        let remaining = max(0, fileLengthFrames - startFrame)
        guard remaining > 0 else {
            onTrackFinished?()
            return
        }
        playerNode.stop()
        playerNode.scheduleSegment(
            file,
            startingFrame: startFrame,
            frameCount: AVAudioFrameCount(remaining),
            at: nil
        ) { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == generation, self.state == .playing else { return }
                // Only fire completion if we actually reached near the end
                if self.currentTime >= max(0, self.duration - 0.6) {
                    self.state = .paused
                    self.currentTime = self.duration
                    self.localProgressTimer?.invalidate()
                    self.onTrackFinished?()
                }
            }
        }
    }

    private func playRemoteStream(url: URL, headers: [String: String]?, isLive: Bool, generation: Int) {
        isUsingAVPlayer = true
        var options: [String: Any] = [:]
        if let headers, !headers.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = headers
        }
        let asset = AVURLAsset(url: url, options: options)
        let item = AVPlayerItem(asset: asset)
        let player = AVPlayer(playerItem: item)
        player.volume = Float(volume)
        self.avPlayer = player

        avPlayerStatusObservation = item.observe(\.status, options: [.new]) { [weak self] observedItem, _ in
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == generation else { return }
                switch observedItem.status {
                case .readyToPlay:
                    let dur = observedItem.duration.seconds
                    self.duration = (dur.isFinite && dur > 0 && !isLive) ? dur : 0
                    player.play()
                    if self.playbackRate != 1.0 {
                        player.rate = self.playbackRate
                    }
                    self.state = .playing
                case .failed:
                    let msg = observedItem.error?.localizedDescription ?? "Stream playback failed"
                    self.state = .error(msg)
                default:
                    break
                }
            }
        }

        avPlayerEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == generation else { return }
                self.state = .paused
                self.onTrackFinished?()
            }
        }

        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        avPlayerTimeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == generation else { return }
                let sec = time.seconds
                if sec.isFinite && sec >= 0 {
                    self.currentTime = sec
                }
            }
        }
    }

    public func pause() {
        guard state == .playing else { return }
        if isUsingAVPlayer {
            avPlayer?.pause()
        } else {
            playerNode.pause()
            localProgressTimer?.invalidate()
        }
        state = .paused
    }

    public func resume() {
        guard state == .paused else { return }
        if isUsingAVPlayer {
            avPlayer?.play()
            if playbackRate != 1.0 {
                avPlayer?.rate = playbackRate
            }
        } else {
            if !avEngine.isRunning {
                try? avEngine.start()
            }
            playerNode.play()
            startLocalProgressTimer()
        }
        state = .playing
    }

    public func seek(to seconds: TimeInterval) {
        let target = min(max(0, seconds), max(duration, 0))
        if isUsingAVPlayer {
            let cmTime = CMTime(seconds: target, preferredTimescale: 600)
            avPlayer?.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
            currentTime = target
        } else {
            guard audioFile != nil else { return }
            let wasPlaying = (state == .playing)
            let frame = AVAudioFramePosition(target * fileSampleRate)
            seekFrameOffset = min(max(0, frame), fileLengthFrames)
            playbackGeneration += 1
            let gen = playbackGeneration
            scheduleLocalFile(fromFrame: seekFrameOffset, generation: gen)
            currentTime = target
            if wasPlaying {
                playerNode.play()
                state = .playing
            }
        }
    }

    public func stop() {
        stopInternal()
        state = .idle
        currentTime = 0
        duration = 0
    }

    private func stopInternal() {
        localProgressTimer?.invalidate()
        localProgressTimer = nil

        playerNode.stop()
        audioFile = nil

        if let observer = avPlayerTimeObserver, let player = avPlayer {
            player.removeTimeObserver(observer)
        }
        avPlayerTimeObserver = nil
        if let endObs = avPlayerEndObserver {
            NotificationCenter.default.removeObserver(endObs)
        }
        avPlayerEndObserver = nil
        avPlayerStatusObservation?.invalidate()
        avPlayerStatusObservation = nil
        avPlayer?.pause()
        avPlayer = nil
    }

    private func startLocalProgressTimer() {
        localProgressTimer?.invalidate()
        localProgressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.isUsingAVPlayer, self.state == .playing else { return }
                if let nodeTime = self.playerNode.lastRenderTime,
                   let playerTime = self.playerNode.playerTime(forNodeTime: nodeTime) {
                    let playedFrames = self.seekFrameOffset + playerTime.sampleTime
                    let seconds = Double(playedFrames) / max(1, self.fileSampleRate)
                    if seconds.isFinite && seconds >= 0 {
                        self.currentTime = min(self.duration, seconds)
                    }
                }
            }
        }
    }
}
