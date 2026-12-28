import Foundation

public enum CuratedCatalog {
    public static let featuredPlaylists: [Playlist] = [
        Playlist(id: "yt:PLgzTt0k8mXzEk586ze4BjvDXR7c-TUSnx", ytid: "PLgzTt0k8mXzEk586ze4BjvDXR7c-TUSnx", title: "Top 50 Global", artworkUrl: "https://charts-images.scdn.co/assets/locale_en/regional/daily/region_global_large.jpg", sourceType: .youtube),
        Playlist(id: "yt:PLDRZlcOmNR1ZpWYFy0TSUQSU-6vt0UIP2", ytid: "PLDRZlcOmNR1ZpWYFy0TSUQSU-6vt0UIP2", title: "Teen Beats", artworkUrl: "https://i.scdn.co/image/ab67706f000000022149e95f03b2747e499b3f2f", sourceType: .youtube),
        Playlist(id: "yt:PLuUt-gc4791lfJJRh-FMS7YzZDS5SUZ_9", ytid: "PLuUt-gc4791lfJJRh-FMS7YzZDS5SUZ_9", title: "Internet Rewind", artworkUrl: "https://i.scdn.co/image/ab67706f0000000294bddc1d05920cce685229c5", sourceType: .youtube),
        Playlist(id: "yt:PLH1a9jqvHSspkYxCtSCBLgW2CxC-B9Gdg", ytid: "PLH1a9jqvHSspkYxCtSCBLgW2CxC-B9Gdg", title: "Goosebumps", artworkUrl: "https://i.scdn.co/image/ab67706f000000020d5e6f861f423ecfac53610b", sourceType: .youtube),
        Playlist(id: "yt:PLoumn5BIsUDd3IH7MVw2XiW9nQKzCFy4O", ytid: "PLoumn5BIsUDd3IH7MVw2XiW9nQKzCFy4O", title: "Best Pop Music Playlist 2026", artworkUrl: "https://i.scdn.co/image/ab67616d0000b273d48b3ca7ced155aa46324088", sourceType: .youtube),
        Playlist(id: "yt:PLmQPPVKNGMHipaJbw0lHPuGPuKQDJkcdn", ytid: "PLmQPPVKNGMHipaJbw0lHPuGPuKQDJkcdn", title: "Lofi Remixes", artworkUrl: "https://i.scdn.co/image/ab67616d0000b273ceeda3baf08689981f6a17a5", sourceType: .youtube)
    ]

    public static let featuredAlbums: [Playlist] = [
        Playlist(id: "yt:PLS5_MK8e_MzSNmCQ3_AqbQL1JOM4Yy-_v", ytid: "PLS5_MK8e_MzSNmCQ3_AqbQL1JOM4Yy-_v", title: "Starboy - The Weeknd", artworkUrl: "https://i.scdn.co/image/ab67616d0000b2734718e2b124f79258be7bc452", sourceType: .album),
        Playlist(id: "yt:PLtdokPm7vPss1TXrV4gr2pnSXmMu-UFF4", ytid: "PLtdokPm7vPss1TXrV4gr2pnSXmMu-UFF4", title: "Dawn FM - The Weeknd", artworkUrl: "https://i.scdn.co/image/ab67616d0000b2734ab2520c2c77a1d66b9ee21d", sourceType: .album),
        Playlist(id: "yt:PLOkPWZS9Q7ECOreiaeGJZ_dA8KlCtsvHN", ytid: "PLOkPWZS9Q7ECOreiaeGJZ_dA8KlCtsvHN", title: "AM - Arctic Monkeys", artworkUrl: "https://i.scdn.co/image/ab67616d0000b2734ae1c4c5c45aabe565499163", sourceType: .album),
        Playlist(id: "yt:PL9tY0BWXOZFuFZ-n1neSQ9R619SDUDSyl", ytid: "PL9tY0BWXOZFuFZ-n1neSQ9R619SDUDSyl", title: "Lover - Taylor Swift", artworkUrl: "https://i.scdn.co/image/ab67616d0000b273d64d9e6e9b7897ead3279cff", sourceType: .album),
        Playlist(id: "yt:PLfSdF_HSSu55q-5p-maISZyr19erpZsTo", ytid: "PLfSdF_HSSu55q-5p-maISZyr19erpZsTo", title: "Harry's House - Harry Styles", artworkUrl: "https://i.scdn.co/image/ab67616d0000b2732e8ed79e177ff6011076f5f0", sourceType: .album)
    ]

    public static let radioStations: [RadioStation] = [
        RadioStation(id: "r_cap_london", name: "Capital London", imageUrl: "https://www.radio.net/300/capitalfmuk.png?version=5949ecef911a9e5232d0dba9643c8ba5b7da9363", streamUrl: "https://media-ssl.musicradio.com/CapitalMP3", genre: "Pop", country: "UK"),
        RadioStation(id: "r_top_hits", name: "Top Hits", imageUrl: "https://static2.mytuner.mobi/media/tvos_radios/407/hot106.c2263eb2.png", streamUrl: "https://cdn.onlyhitsradio.net/tophits", genre: "Pop", country: "US"),
        RadioStation(id: "r_bigfm", name: "bigFM", imageUrl: "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSrP01loD-Ip9YGCPJg11UekrqSwGIfOvIxBexLvKJ1BBQQcKe-HM3kNpep&s=10", streamUrl: "https://stream.bigfm.de/deutschland/mp3-128/", genre: "Pop", country: "Germany"),
        RadioStation(id: "r_kissfm", name: "KissFM 104,5", imageUrl: "https://static2.mytuner.mobi/media/tvos_radios/192/kissfm-1045.9092a318.png", streamUrl: "https://ice-11.spilarinn.is/kissfm", genre: "Pop", country: "Iceland"),
        RadioStation(id: "r_rockfm", name: "RockFM", imageUrl: "https://static.wikia.nocookie.net/logopedia/images/3/31/Let%C3%B6lt%C3%A9s_%281%29.jpg/revision/latest", streamUrl: "https://rockfm-cope-rrcast.flumotion.com/cope/rockfm-low.mp3", genre: "Rock", country: "Spain"),
        RadioStation(id: "r_radio1_rock", name: "Radio 1 Rock", imageUrl: "https://upload.wikimedia.org/wikipedia/commons/6/64/Radio1rock.png", streamUrl: "https://play.global.audio/radio1rock128", genre: "Rock", country: "Bulgaria"),
        RadioStation(id: "r_global_rnb", name: "Global RnB", imageUrl: "https://i.imgur.com/1sX3Z5M.png", streamUrl: "https://stream.rcs.revma.com/4g2r43c09k8uv", genre: "R&B", country: "Global"),
        RadioStation(id: "r_technobase", name: "Technobase.FM", imageUrl: "https://www.technobase.fm/favicon.ico", streamUrl: "https://listen.technobase.fm/tunein-mp3", genre: "Electronic", country: "Germany"),
        RadioStation(id: "r_housetime", name: "Housetime.FM", imageUrl: "https://www.housetime.fm/favicon.ico", streamUrl: "https://listen.housetime.fm/tunein-mp3", genre: "House", country: "Germany"),
        RadioStation(id: "r_trancebase", name: "Trancebase.FM", imageUrl: "https://www.trancebase.fm/favicon.ico", streamUrl: "https://listen.trancebase.fm/tunein-mp3", genre: "Trance", country: "Germany"),
        RadioStation(id: "r_lofi", name: "Lofi Radio", imageUrl: "https://i.scdn.co/image/ab67616d0000b273ceeda3baf08689981f6a17a5", streamUrl: "https://play.streamafrica.net/lofiradio", genre: "Lofi", country: "Global"),
        RadioStation(id: "r_181fm", name: "181.FM Power", imageUrl: "https://www.181.fm/images/181logo.png", streamUrl: "https://listen.181fm.com/181-power_128k.mp3", genre: "Pop", country: "US"),
        RadioStation(id: "r_swr1", name: "SWR1", imageUrl: "https://upload.wikimedia.org/wikipedia/commons/thumb/3/34/SWR1_Logo.svg/320px-SWR1_Logo.svg.png", streamUrl: "https://liveradio.swr.de/sw282p3/swr1bw/play.mp3", genre: "Pop/Rock", country: "Germany"),
        RadioStation(id: "r_swr3", name: "SWR3", imageUrl: "https://upload.wikimedia.org/wikipedia/commons/thumb/8/87/SWR3_Logo.svg/320px-SWR3_Logo.svg.png", streamUrl: "https://liveradio.swr.de/sw282p3/swr3/play.mp3", genre: "Pop", country: "Germany"),
        RadioStation(id: "r_dasding", name: "DASDING", imageUrl: "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f8/DASDING_Logo.svg/320px-DASDING_Logo.svg.png", streamUrl: "https://liveradio.swr.de/sw282p3/dasding/play.mp3", genre: "Hip-Hop/Pop", country: "Germany"),
        RadioStation(id: "r_1live", name: "1LIVE", imageUrl: "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c8/1LIVE_Logo.svg/320px-1LIVE_Logo.svg.png", streamUrl: "https://wdr-1live-live.icecastssl.wdr.de/wdr/1live/live/mp3/128/stream.mp3", genre: "Pop/Dance", country: "Germany")
    ]
}
