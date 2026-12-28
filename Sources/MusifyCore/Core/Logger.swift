import Foundation
import os

public actor AppLogger {
    public static let shared = AppLogger()

    private let osLog = os.Logger(subsystem: "com.musify.macos", category: "Musify")
    private var entries: [LogEntry] = []
    private let maxEntries = 1000

    public struct LogEntry: Sendable, Identifiable, Codable {
        public let id: UUID
        public let timestamp: Date
        public let level: Level
        public let category: String
        public let message: String

        public enum Level: String, Sendable, Codable {
            case debug = "DEBUG"
            case info = "INFO"
            case warning = "WARN"
            case error = "ERROR"
        }
    }

    public func log(_ message: String, level: LogEntry.Level = .info, category: String = "General") {
        let entry = LogEntry(id: UUID(), timestamp: Date(), level: level, category: category, message: message)
        entries.append(entry)
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
        switch level {
        case .debug: osLog.debug("[\(category)] \(message)")
        case .info: osLog.info("[\(category)] \(message)")
        case .warning: osLog.warning("[\(category)] \(message)")
        case .error: osLog.error("[\(category)] \(message)")
        }
    }

    public func recentLogs() -> [LogEntry] {
        entries
    }

    public func exportLogsText() -> String {
        let formatter = ISO8601DateFormatter()
        return entries.map { "[\(formatter.string(from: $0.timestamp))] [\($0.level.rawValue)] [\($0.category)] \($0.message)" }
            .joined(separator: "\n")
    }

    public func clear() {
        entries.removeAll()
    }
}
