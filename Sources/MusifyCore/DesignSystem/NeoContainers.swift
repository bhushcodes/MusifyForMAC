import SwiftUI

public struct NeoCard<Content: View>: View {
    let backgroundColor: Color?
    let borderWidth: CGFloat
    let shadowOffset: CGFloat
    let padding: CGFloat
    let content: Content

    public init(
        backgroundColor: Color? = nil,
        borderWidth: CGFloat = 1,
        shadowOffset: CGFloat = 4,
        padding: CGFloat = 16,
        @ViewBuilder content: () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.borderWidth = borderWidth
        self.shadowOffset = shadowOffset
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .neoSurface(borderWidth: borderWidth, shadowOffset: shadowOffset, background: backgroundColor, cornerRadius: 18)
    }
}

public struct NeoDialog<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let accentColor: Color
    let onClose: () -> Void
    let content: Content

    public init(
        title: String,
        accentColor: Color = NeoColor.electricYellow,
        onClose: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.accentColor = accentColor
        self.onClose = onClose
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(NeoFont.heading(16, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                Spacer()
                NeoIconButton(icon: "xmark", size: 28, color: NeoColor.coral, accessibilityLabel: "Close dialog", action: onClose)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(accentColor.opacity(0.22))
            .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.white.opacity(0.2)), alignment: .bottom)

            content
                .padding(18)
        }
        .frame(minWidth: 360, maxWidth: 520)
        .neoSurface(borderWidth: 1, shadowOffset: 8, cornerRadius: 20)
    }
}

public struct NeoPopover<Content: View>: View {
    let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(14)
            .neoSurface(borderWidth: 1, shadowOffset: 6, cornerRadius: 16)
    }
}

public struct NeoContextMenu: ViewModifier {
    let items: [NeoContextMenuItem]

    public struct NeoContextMenuItem: Identifiable {
        public let id = UUID()
        public let title: String
        public let icon: String
        public let action: () -> Void

        public init(_ title: String, icon: String, action: @escaping () -> Void) {
            self.title = title
            self.icon = icon
            self.action = action
        }
    }

    public func body(content: Content) -> some View {
        content.contextMenu {
            ForEach(items) { item in
                Button(action: item.action) {
                    Label(item.title, systemImage: item.icon)
                }
            }
        }
    }
}

public extension View {
    func neoContextMenu(_ items: [NeoContextMenu.NeoContextMenuItem]) -> some View {
        modifier(NeoContextMenu(items: items))
    }
}

public struct NeoNotification: View {
    @Environment(\.colorScheme) private var colorScheme

    public enum Kind {
        case info, success, warning, error

        var color: Color {
            switch self {
            case .info: return NeoColor.skyBlue
            case .success: return NeoColor.limeGreen
            case .warning: return NeoColor.electricYellow
            case .error: return NeoColor.coral
            }
        }

        var icon: String {
            switch self {
            case .info: return "info.circle.fill"
            case .success: return "checkmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.octagon.fill"
            }
        }
    }

    let message: String
    let kind: Kind
    let onDismiss: (() -> Void)?

    public init(message: String, kind: Kind = .info, onDismiss: (() -> Void)? = nil) {
        self.message = message
        self.kind = kind
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: kind.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(kind.color)
            Text(message)
                .font(NeoFont.body(13, weight: .semibold))
                .foregroundStyle(NeoColor.textPrimary(colorScheme))
            Spacer(minLength: 8)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .neoSurface(borderWidth: 1, shadowOffset: 6, background: kind.color, cornerRadius: 14)
    }
}

public struct NeoTooltip: View {
    @Environment(\.colorScheme) private var colorScheme
    let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .font(NeoFont.technical(11, weight: .semibold))
            .foregroundStyle(NeoColor.textPrimary(colorScheme))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .neoSurface(borderWidth: 1, shadowOffset: 3, cornerRadius: 10)
    }
}
