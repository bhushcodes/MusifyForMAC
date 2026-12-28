import Foundation

public struct ProxyEndpoint: Codable, Hashable, Sendable, Identifiable {
    public var id: String { "\(host):\(port)" }
    public let host: String
    public let port: Int
    public let isHTTPS: Bool

    public init(host: String, port: Int, isHTTPS: Bool = true) {
        self.host = host
        self.port = port
        self.isHTTPS = isHTTPS
    }
}

public actor ProxyService {
    public static let shared = ProxyService()

    private var cachedProxies: [ProxyEndpoint] = []
    private var failedProxies: [String: Date] = [:]
    private let blocklistDuration: TimeInterval = 30 * 60
    public var isEnabled: Bool = false
    public var customProxy: ProxyEndpoint?

    private let proxySources = [
        "https://api.proxyscrape.com/v4/free-proxy-list/get?request=display_proxies&protocol=http&proxy_format=ipport&format=text&timeout=5000",
        "https://raw.githubusercontent.com/roosterkid/openproxylist/main/HTTPS.txt",
        "https://raw.githubusercontent.com/proxifly/free-proxy-list/main/proxies/protocols/http/data.txt"
    ]

    public init() {}

    public func configure(enabled: Bool, customProxy: ProxyEndpoint? = nil) {
        self.isEnabled = enabled
        self.customProxy = customProxy
    }

    public func makeURLSession(timeout: TimeInterval = 15) -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout * 2

        if isEnabled, let proxy = activeProxy() {
            config.connectionProxyDictionary = [
                kCFNetworkProxiesHTTPEnable as String: true,
                kCFNetworkProxiesHTTPProxy as String: proxy.host,
                kCFNetworkProxiesHTTPPort as String: proxy.port,
                "HTTPSEnable": true,
                "HTTPSProxy": proxy.host,
                "HTTPSPort": proxy.port
            ]
        }
        return URLSession(configuration: config)
    }

    public func activeProxy() -> ProxyEndpoint? {
        if let customProxy { return customProxy }
        let now = Date()
        return cachedProxies.first { proxy in
            if let failedAt = failedProxies[proxy.id] {
                return now.timeIntervalSince(failedAt) > blocklistDuration
            }
            return true
        }
    }

    public func markFailed(_ proxy: ProxyEndpoint) {
        failedProxies[proxy.id] = Date()
    }

    public func refreshProxyList() async -> [ProxyEndpoint] {
        var found: [ProxyEndpoint] = []
        for source in proxySources {
            guard let url = URL(string: source) else { continue }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let text = String(data: data, encoding: .utf8) {
                    for line in text.split(whereSeparator: \.isNewline) {
                        let cleaned = line.replacingOccurrences(of: "http://", with: "")
                            .replacingOccurrences(of: "https://", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        let parts = cleaned.split(separator: ":")
                        if parts.count == 2,
                           let port = Int(parts[1]),
                           Self.isPublicIPv4(String(parts[0])) {
                            found.append(ProxyEndpoint(host: String(parts[0]), port: port))
                        }
                    }
                }
            } catch {
                continue
            }
        }
        cachedProxies = Array(Set(found))
        return cachedProxies
    }

    public static func isPublicIPv4(_ host: String) -> Bool {
        let octets = host.split(separator: ".").compactMap { Int($0) }
        guard octets.count == 4, octets.allSatisfy({ (0...255).contains($0) }) else { return false }
        if octets[0] == 10 || octets[0] == 127 || octets[0] == 0 { return false }
        if octets[0] == 172 && (16...31).contains(octets[1]) { return false }
        if octets[0] == 192 && octets[1] == 168 { return false }
        if octets[0] == 100 && (64...127).contains(octets[1]) { return false } // CGNAT
        if octets[0] == 169 && octets[1] == 254 { return false } // Link-local
        return true
    }
}
