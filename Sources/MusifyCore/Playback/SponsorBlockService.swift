import Foundation

public actor SponsorBlockService {
    public static let defaultCategories = [
        "sponsor",
        "selfpromo",
        "interaction",
        "intro",
        "outro",
        "music_offtopic"
    ]

    private struct RawSegment: Decodable {
        let category: String
        let segment: [Double]
    }

    private var cache: [String: [SponsorSegment]] = [:]

    public init() {}

    public func fetchSkipSegments(videoID: String, categories: [String] = defaultCategories) async -> [SponsorSegment] {
        let cacheKey = "\(videoID)_\(categories.sorted().joined(separator: ","))"
        if let cached = cache[cacheKey] {
            return cached
        }

        guard var components = URLComponents(string: "https://sponsor.ajay.app/api/skipSegments") else {
            return []
        }
        var queryItems = [
            URLQueryItem(name: "videoID", value: videoID),
            URLQueryItem(name: "actionType", value: "skip")
        ]
        for category in categories {
            queryItems.append(URLQueryItem(name: "category", value: category))
        }
        components.queryItems = queryItems

        guard let url = components.url else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 6

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                cache[cacheKey] = []
                return []
            }
            let raw = try JSONDecoder().decode([RawSegment].self, from: data)
            let parsed = raw.compactMap { item -> SponsorSegment? in
                guard item.segment.count >= 2, item.segment[1] > item.segment[0] else { return nil }
                return SponsorSegment(category: item.category, startTime: item.segment[0], endTime: item.segment[1])
            }
            let merged = Self.mergeSegments(parsed)
            cache[cacheKey] = merged
            return merged
        } catch {
            return []
        }
    }

    public static func mergeSegments(_ segments: [SponsorSegment]) -> [SponsorSegment] {
        guard !segments.isEmpty else { return [] }
        let sorted = segments.sorted { $0.startTime < $1.startTime }
        var result: [SponsorSegment] = [sorted[0]]
        for seg in sorted.dropFirst() {
            if let last = result.last, seg.startTime <= last.endTime {
                let merged = SponsorSegment(
                    category: last.category,
                    startTime: last.startTime,
                    endTime: max(last.endTime, seg.endTime)
                )
                result[result.count - 1] = merged
            } else {
                result.append(seg)
            }
        }
        return result
    }
}
