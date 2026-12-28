import SwiftUI
import AppKit

public enum NeoColor {
    // Vibrant Glassmorphism Accents
    public static let electricYellow = Color(hex: 0x22D3EE) // Luminous Cyan accent
    public static let coral = Color(hex: 0xF43F5E)          // Rose Coral
    public static let limeGreen = Color(hex: 0x10B981)      // Emerald Mint
    public static let skyBlue = Color(hex: 0x60A5FA)        // Soft Sky Blue
    public static let lavender = Color(hex: 0xA855F7)       // Neon Violet
    public static let offWhite = Color(hex: 0xF8FAFC)
    public static let white = Color(hex: 0xFFFFFF)
    public static let black = Color(hex: 0x0F172A)
    public static let darkBackground = Color(hex: 0x090D16)
    public static let darkSurface = Color(hex: 0x131A2B)

    public static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.62)
    }

    public static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.clear : Color.clear
    }

    public static func textPrimary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A)
    }

    public static func textSecondary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xCBD5E1) : Color(hex: 0x475569)
    }

    public static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.20) : Color.white.opacity(0.65)
    }

    public static func shadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.45) : Color(hex: 0x0F172A).opacity(0.12)
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public enum NeoFont {
    public static func registerBundledFonts() {
        let subdirs: [String?] = ["Fonts", nil]
        for subdir in subdirs {
            if let fontURLs = Bundle.module.urls(forResourcesWithExtension: "ttf", subdirectory: subdir) {
                for url in fontURLs {
                    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
                }
            }
        }
    }

    public static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        Font.custom("Space Grotesk", size: size).weight(weight)
    }

    public static func heading(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        Font.custom("Space Grotesk", size: size).weight(weight)
    }

    public static func body(_ size: CGFloat = 14, weight: Font.Weight = .medium) -> Font {
        Font.custom("Inter", size: size).weight(weight)
    }

    public static func mono(_ size: CGFloat = 12, weight: Font.Weight = .medium) -> Font {
        Font.custom("JetBrains Mono", size: size).weight(weight)
    }

    public static func technical(_ size: CGFloat = 11, weight: Font.Weight = .semibold) -> Font {
        Font.custom("JetBrains Mono", size: size).weight(weight)
    }
}

public struct NeoGlassBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(hex: 0x090D16), Color(hex: 0x131B2E), Color(hex: 0x0F172A)]
                    : [Color(hex: 0xE0E7FF), Color(hex: 0xF0FDFA), Color(hex: 0xFCE7F3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(NeoColor.lavender.opacity(colorScheme == .dark ? 0.25 : 0.22))
                .frame(width: 460, height: 460)
                .blur(radius: 110)
                .offset(x: -240, y: -180)
            Circle()
                .fill(NeoColor.electricYellow.opacity(colorScheme == .dark ? 0.18 : 0.22))
                .frame(width: 420, height: 420)
                .blur(radius: 100)
                .offset(x: 260, y: 180)
            Circle()
                .fill(NeoColor.coral.opacity(colorScheme == .dark ? 0.14 : 0.15))
                .frame(width: 340, height: 340)
                .blur(radius: 100)
                .offset(x: 180, y: -200)
        }
        .ignoresSafeArea()
    }
}

public struct NeoShadowModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let borderWidth: CGFloat
    let shadowOffset: CGFloat
    let backgroundColor: Color?
    let cornerRadius: CGFloat

    public init(borderWidth: CGFloat = 1, shadowOffset: CGFloat = 4, backgroundColor: Color? = nil, cornerRadius: CGFloat = 14) {
        self.borderWidth = borderWidth
        self.shadowOffset = shadowOffset
        self.backgroundColor = backgroundColor
        self.cornerRadius = cornerRadius
    }

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if let backgroundColor {
                        shape.fill(backgroundColor.opacity(colorScheme == .dark ? 0.26 : 0.35))
                    } else {
                        shape.fill(NeoColor.surface(colorScheme))
                    }
                }
            }
            .clipShape(shape)
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.32 : 0.85),
                            Color.white.opacity(colorScheme == .dark ? 0.08 : 0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1, borderWidth * 0.5)
                )
            )
            .shadow(color: NeoColor.shadow(colorScheme), radius: max(6, shadowOffset * 2.5), x: 0, y: max(2, shadowOffset))
    }
}

public extension View {
    func neoSurface(
        borderWidth: CGFloat = 1,
        shadowOffset: CGFloat = 4,
        background: Color? = nil,
        cornerRadius: CGFloat = 14
    ) -> some View {
        modifier(NeoShadowModifier(borderWidth: borderWidth, shadowOffset: shadowOffset, backgroundColor: background, cornerRadius: cornerRadius))
    }
}
