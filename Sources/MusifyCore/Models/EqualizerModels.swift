import Foundation
import GRDB

public struct EqualizerPreset: Identifiable, Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "equalizer_presets"

    public var id: String
    public var name: String
    public var isBuiltIn: Bool
    public var bandGainsJson: String
    public var bassBoostDb: Double

    public var bandGains: [Double] {
        get {
            guard let data = bandGainsJson.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([Double].self, from: data) else {
                return Array(repeating: 0.0, count: 10)
            }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let json = String(data: data, encoding: .utf8) {
                bandGainsJson = json
            }
        }
    }

    public init(id: String = UUID().uuidString, name: String, isBuiltIn: Bool = false, bandGains: [Double], bassBoostDb: Double = 0) {
        self.id = id
        self.name = name
        self.isBuiltIn = isBuiltIn
        let data = (try? JSONEncoder().encode(bandGains)) ?? Data("[]".utf8)
        self.bandGainsJson = String(data: data, encoding: .utf8) ?? "[]"
        self.bassBoostDb = bassBoostDb
    }

    public static let standardFrequenciesHz: [Float] = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]

    public static let builtInPresets: [EqualizerPreset] = [
        EqualizerPreset(id: "flat", name: "Flat", isBuiltIn: true, bandGains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        EqualizerPreset(id: "rock", name: "Rock", isBuiltIn: true, bandGains: [5, 4, 2, -1, -2, 0, 2, 4, 5, 5]),
        EqualizerPreset(id: "pop", name: "Pop", isBuiltIn: true, bandGains: [-1, 2, 4, 4, 2, 0, -1, -1, 1, 2]),
        EqualizerPreset(id: "jazz", name: "Jazz", isBuiltIn: true, bandGains: [3, 2, 1, 2, -1, -1, 0, 2, 3, 4]),
        EqualizerPreset(id: "classical", name: "Classical", isBuiltIn: true, bandGains: [4, 3, 2, 1, -1, -1, 0, 2, 3, 4]),
        EqualizerPreset(id: "electronic", name: "Electronic", isBuiltIn: true, bandGains: [6, 5, 2, 0, -2, 0, 1, 3, 5, 6]),
        EqualizerPreset(id: "hiphop", name: "Hip-Hop", isBuiltIn: true, bandGains: [6, 5, 3, 1, -1, -1, 1, 0, 2, 3]),
        EqualizerPreset(id: "acoustic", name: "Acoustic", isBuiltIn: true, bandGains: [3, 2, 1, 1, 2, 1, 2, 3, 2, 1]),
        EqualizerPreset(id: "vocal", name: "Vocal", isBuiltIn: true, bandGains: [-2, -1, 1, 3, 5, 5, 4, 2, 0, -1]),
        EqualizerPreset(id: "bass_boost", name: "Bass Boost", isBuiltIn: true, bandGains: [8, 7, 5, 3, 1, 0, -1, -1, -2, -2], bassBoostDb: 6.0)
    ]
}
