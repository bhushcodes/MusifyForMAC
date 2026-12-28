import Foundation

@MainActor
public final class RadioService: ObservableObject {
    @Published public private(set) var stations: [RadioStation] = []
    @Published public private(set) var directoryStations: [RadioStation] = []
    @Published public private(set) var isLoadingDirectory = false

    private let radioRepo: RadioRepository

    public init(radioRepo: RadioRepository) {
        self.radioRepo = radioRepo
    }

    public func loadStations() async {
        do {
            try await radioRepo.seedStationsIfNeeded(CuratedCatalog.radioStations)
            stations = try await radioRepo.fetchAll()
        } catch {
            await AppLogger.shared.log("Failed to load radio stations: \(error)", level: .error, category: "Radio")
        }
    }

    public func toggleLike(_ station: RadioStation) async {
        _ = try? await radioRepo.toggleLike(stationId: station.id)
        await loadStations()
    }

    public func markPlayed(_ station: RadioStation) async {
        try? await radioRepo.markPlayed(stationId: station.id)
        await loadStations()
    }

    public func searchDirectory(query: String = "", tag: String = "", country: String = "") async {
        isLoadingDirectory = true
        defer { isLoadingDirectory = false }

        var comps = URLComponents(string: "https://de1.api.radio-browser.info/json/stations/search")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: "30"),
            URLQueryItem(name: "hidebroken", value: "true"),
            URLQueryItem(name: "order", value: "votes"),
            URLQueryItem(name: "reverse", value: "true")
        ]
        if !query.isEmpty { items.append(URLQueryItem(name: "name", value: query)) }
        if !tag.isEmpty { items.append(URLQueryItem(name: "tag", value: tag)) }
        if !country.isEmpty { items.append(URLQueryItem(name: "country", value: country)) }
        comps.queryItems = items

        guard let url = comps.url else { return }
        var req = URLRequest(url: url)
        req.setValue("MusifyMac/1.0", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 10

        struct RBStation: Decodable {
            let stationuuid: String
            let name: String
            let url_resolved: String?
            let url: String
            let favicon: String?
            let tags: String?
            let country: String?
        }

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder().decode([RBStation].self, from: data)
            directoryStations = decoded.compactMap { rb in
                let stream = rb.url_resolved ?? rb.url
                guard !stream.isEmpty else { return nil }
                let genre = rb.tags?.split(separator: ",").first.map(String.init) ?? "Radio"
                return RadioStation(
                    id: "rb_\(rb.stationuuid)",
                    name: rb.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    imageUrl: rb.favicon?.isEmpty == false ? rb.favicon : nil,
                    streamUrl: stream,
                    genre: genre.capitalized,
                    country: rb.country
                )
            }
        } catch {
            await AppLogger.shared.log("Radio Browser search failed: \(error)", level: .warning, category: "Radio")
        }
    }
}
