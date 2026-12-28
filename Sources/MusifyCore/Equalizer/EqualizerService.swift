import Foundation
import AVFoundation
import GRDB

@MainActor
public final class EqualizerService: ObservableObject {
    @Published public private(set) var isEnabled: Bool = false
    @Published public private(set) var bandGains: [Double] = Array(repeating: 0.0, count: 10)
    @Published public private(set) var bassBoostDb: Double = 0.0
    @Published public private(set) var activePresetId: String = "flat"
    @Published public private(set) var presets: [EqualizerPreset] = EqualizerPreset.builtInPresets

    public let eqNode: AVAudioUnitEQ
    private let db: DatabaseQueue
    private let settingsRepo: SettingsRepository

    public init(db: DatabaseQueue, settingsRepo: SettingsRepository) {
        self.db = db
        self.settingsRepo = settingsRepo
        self.eqNode = AVAudioUnitEQ(numberOfBands: 10)
        configureBands()
    }

    private func configureBands() {
        let freqs = EqualizerPreset.standardFrequenciesHz
        for (index, band) in eqNode.bands.enumerated() {
            band.filterType = .parametric
            band.frequency = freqs[index]
            band.bandwidth = 1.0
            band.gain = 0.0
            band.bypass = false
        }
        eqNode.bypass = true
    }

    public func loadPersistedState() async {
        do {
            isEnabled = try await settingsRepo.get("equalizerEnabled", default: false)
            let savedGains = try await settingsRepo.get("equalizerBandGains", default: Array(repeating: 0.0, count: 10))
            if savedGains.count == 10 {
                bandGains = savedGains
            }
            bassBoostDb = try await settingsRepo.get("equalizerBassBoostDb", default: 0.0)
            activePresetId = try await settingsRepo.get("equalizerPresetId", default: "flat")
            presets = try await db.read { db in
                try EqualizerPreset.fetchAll(db)
            }
            if presets.isEmpty {
                presets = EqualizerPreset.builtInPresets
            }
            applyToAudioNode()
        } catch {
            await AppLogger.shared.log("Failed to load EQ state: \(error)", level: .error, category: "Equalizer")
        }
    }

    public func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        applyToAudioNode()
        Task {
            try? await settingsRepo.set("equalizerEnabled", value: enabled)
        }
    }

    public func setBandGain(index: Int, gain: Double) {
        guard index >= 0 && index < 10 else { return }
        let clamped = min(12.0, max(-12.0, gain))
        bandGains[index] = clamped
        activePresetId = "custom"
        applyToAudioNode()
        persistGains()
    }

    public func setBassBoost(_ dbValue: Double) {
        bassBoostDb = min(12.0, max(0.0, dbValue))
        applyToAudioNode()
        Task {
            try? await settingsRepo.set("equalizerBassBoostDb", value: bassBoostDb)
        }
    }

    public func applyPreset(_ preset: EqualizerPreset) {
        let gains = preset.bandGains
        if gains.count == 10 {
            bandGains = gains
        }
        bassBoostDb = preset.bassBoostDb
        activePresetId = preset.id
        applyToAudioNode()
        persistGains()
        Task {
            try? await settingsRepo.set("equalizerPresetId", value: preset.id)
            try? await settingsRepo.set("equalizerBassBoostDb", value: bassBoostDb)
        }
    }

    public func reset() {
        bandGains = Array(repeating: 0.0, count: 10)
        bassBoostDb = 0.0
        activePresetId = "flat"
        applyToAudioNode()
        persistGains()
    }

    public func saveCustomPreset(name: String) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let preset = EqualizerPreset(
            id: "custom_\(UUID().uuidString)",
            name: trimmed,
            isBuiltIn: false,
            bandGains: bandGains,
            bassBoostDb: bassBoostDb
        )
        do {
            try await db.write { db in
                try preset.save(db)
            }
            presets = try await db.read { db in
                try EqualizerPreset.fetchAll(db)
            }
            activePresetId = preset.id
            try? await settingsRepo.set("equalizerPresetId", value: preset.id)
        } catch {
            await AppLogger.shared.log("Failed to save custom EQ preset: \(error)", level: .error, category: "Equalizer")
        }
    }

    public func deleteCustomPreset(_ preset: EqualizerPreset) async {
        guard !preset.isBuiltIn else { return }
        do {
            _ = try await db.write { db in
                try EqualizerPreset.deleteOne(db, key: preset.id)
            }
            presets.removeAll { $0.id == preset.id }
        } catch {
            await AppLogger.shared.log("Failed to delete custom EQ preset: \(error)", level: .error, category: "Equalizer")
        }
    }

    private func applyToAudioNode() {
        eqNode.bypass = !isEnabled
        for i in 0..<min(10, eqNode.bands.count) {
            let bassExtra = i < 3 ? bassBoostDb * (i == 0 ? 1.0 : (i == 1 ? 0.7 : 0.4)) : 0.0
            let effective = min(12.0, max(-12.0, bandGains[i] + bassExtra))
            eqNode.bands[i].gain = Float(effective)
        }
    }

    private func persistGains() {
        let snapshot = bandGains
        let presetId = activePresetId
        Task {
            try? await settingsRepo.set("equalizerBandGains", value: snapshot)
            try? await settingsRepo.set("equalizerPresetId", value: presetId)
        }
    }
}
