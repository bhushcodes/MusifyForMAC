import Foundation

public enum TimeFormatter {
    public static func formatDuration(seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let totalSeconds = Int(seconds.rounded(.down))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    public static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    public static func formatMinutes(_ totalSeconds: Int) -> String {
        let mins = totalSeconds / 60
        if mins >= 60 {
            let hours = mins / 60
            let remMins = mins % 60
            return "\(hours)h \(remMins)m"
        }
        return "\(mins) min"
    }
}

public enum StringNormalizer {
    public static func stripDiacritics(_ input: String) -> String {
        input.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }

    public static func cleanYouTubeTitle(_ rawTitle: String, artist: String? = nil) -> String {
        var title = rawTitle
        let noisePatterns = [
            #"\(Official\s*(Music\s*)?Video\)"#,
            #"\[Official\s*(Music\s*)?Video\]"#,
            #"\(Official\s*Audio\)"#,
            #"\[Official\s*Audio\]"#,
            #"\(Lyric\s*Video\)"#,
            #"\[Lyrics?\]"#,
            #"\(Lyrics?\)"#,
            #"\(Audio\)"#,
            #"\[Audio\]"#,
            #"\(HD\)"#,
            #"\(4K\)"#,
            #"-?\s*Remastered(\s*\d{4})?"#
        ]
        for pattern in noisePatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                title = regex.stringByReplacingMatches(in: title, range: NSRange(title.startIndex..., in: title), withTemplate: "")
            }
        }
        if let artist, !artist.isEmpty {
            let prefix = "\(artist) - "
            if title.lowercased().hasPrefix(prefix.lowercased()) {
                title = String(title.dropFirst(prefix.count))
            }
        }
        return title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func cleanArtistName(_ rawArtist: String) -> String {
        var name = rawArtist
        if name.hasSuffix(" - Topic") {
            name = String(name.dropLast(" - Topic".count))
        }
        if name.hasSuffix("VEVO") && name.count > 4 {
            name = String(name.dropLast(4))
        }
        return name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
