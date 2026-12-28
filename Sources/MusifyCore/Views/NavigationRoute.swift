import Foundation

public enum SidebarRoute: String, CaseIterable, Identifiable, Hashable, Sendable {
    // DISCOVER
    case home
    case explore
    case search
    case trending
    case newReleases

    // YOUR MUSIC
    case library
    case favorites
    case playlists
    case albums
    case artists
    case downloads
    case localMusic

    // OTHER
    case radio
    case listeningRecap
    case recentlyPlayed
    case mostPlayed

    // BOTTOM
    case settings
    case about

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .search: return "Search"
        case .trending: return "Trending"
        case .newReleases: return "New Releases"
        case .library: return "Library"
        case .favorites: return "Favorites"
        case .playlists: return "Playlists"
        case .albums: return "Albums"
        case .artists: return "Artists"
        case .downloads: return "Downloads"
        case .localMusic: return "Local Music"
        case .radio: return "Radio"
        case .listeningRecap: return "Listening Recap"
        case .recentlyPlayed: return "Recently Played"
        case .mostPlayed: return "Most Played"
        case .settings: return "Settings"
        case .about: return "About"
        }
    }

    public var icon: String {
        switch self {
        case .home: return "house.fill"
        case .explore: return "safari.fill"
        case .search: return "magnifyingglass"
        case .trending: return "flame.fill"
        case .newReleases: return "sparkles"
        case .library: return "books.vertical.fill"
        case .favorites: return "heart.fill"
        case .playlists: return "music.note.list"
        case .albums: return "square.stack.fill"
        case .artists: return "person.2.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .localMusic: return "folder.fill"
        case .radio: return "antenna.radiowaves.left.and.right"
        case .listeningRecap: return "chart.bar.fill"
        case .recentlyPlayed: return "clock.fill"
        case .mostPlayed: return "star.fill"
        case .settings: return "gearshape.fill"
        case .about: return "info.circle.fill"
        }
    }

    public static let discoverRoutes: [SidebarRoute] = [.home, .explore, .search, .trending, .newReleases]
    public static let yourMusicRoutes: [SidebarRoute] = [.library, .favorites, .playlists, .albums, .artists, .downloads, .localMusic]
    public static let otherRoutes: [SidebarRoute] = [.radio, .listeningRecap, .recentlyPlayed, .mostPlayed]
    public static let bottomRoutes: [SidebarRoute] = [.settings, .about]
}

public enum DetailDestination: Hashable, Sendable {
    case playlist(Playlist)
    case artist(Artist)
    case spotifyImport
    case localSync
    case equalizer
}
