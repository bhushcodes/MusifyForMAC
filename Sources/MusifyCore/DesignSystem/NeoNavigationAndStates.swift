import SwiftUI

public struct NeoSidebarItem: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    let title: String
    let icon: String
    let isSelected: Bool
    let accentColor: Color
    let badge: String?
    let action: () -> Void

    public init(
        title: String,
        icon: String,
        isSelected: Bool,
        accentColor: Color = NeoColor.electricYellow,
        badge: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.accentColor = accentColor
        self.badge = badge
        self.action = action
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? accentColor : NeoColor.textSecondary(colorScheme))
                    .frame(width: 18)
                Text(title)
                    .font(NeoFont.body(13, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)
                Spacer()
                if let badge {
                    NeoBadge(badge, color: NeoColor.coral)
                }
            }
            .foregroundStyle(NeoColor.textPrimary(colorScheme))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    shape.fill(.ultraThinMaterial)
                        .overlay(shape.fill(accentColor.opacity(colorScheme == .dark ? 0.25 : 0.35)))
                } else if isHovered {
                    shape.fill(Color.white.opacity(colorScheme == .dark ? 0.08 : 0.35))
                }
            }
            .overlay(
                shape.stroke(isSelected ? Color.white.opacity(0.45) : Color.clear, lineWidth: 1)
            )
            .shadow(color: isSelected ? NeoColor.shadow(colorScheme) : .clear, radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

public struct NeoSidebar<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .background(.ultraThinMaterial)
        .overlay(Rectangle().frame(width: 1).foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.14 : 0.45)), alignment: .trailing)
    }
}

public struct NeoEmptyState: View {
    @Environment(\.colorScheme) private var colorScheme
    let icon: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?

    public init(
        icon: String = "music.note.list",
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        NeoCard(borderWidth: 1, shadowOffset: 6, padding: 28) {
            VStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? NeoColor.white : NeoColor.black)
                    .padding(16)
                    .background(Circle().fill(NeoColor.electricYellow.opacity(0.4)))
                    .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 1))

                Text(title)
                    .font(NeoFont.heading(20, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))

                Text(message)
                    .font(NeoFont.body(14, weight: .medium))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)

                if let actionTitle, let action {
                    NeoButton(actionTitle, color: NeoColor.limeGreen, action: action)
                        .padding(.top, 4)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

public struct NeoLoadingView: View {
    @Environment(\.colorScheme) private var colorScheme
    let message: String

    public init(_ message: String = "Loading...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text(message.uppercased())
                .font(NeoFont.technical(12, weight: .bold))
                .foregroundStyle(NeoColor.textPrimary(colorScheme))
        }
        .padding(24)
        .neoSurface(borderWidth: 1, shadowOffset: 5, background: NeoColor.skyBlue, cornerRadius: 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

public struct NeoErrorView: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let message: String
    let retryAction: (() -> Void)?

    public init(title: String = "Something went wrong", message: String, retryAction: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.retryAction = retryAction
    }

    public var body: some View {
        NeoCard(backgroundColor: NeoColor.coral.opacity(0.25), borderWidth: 1, shadowOffset: 6, padding: 24) {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(NeoColor.coral)
                    .padding(12)
                    .background(Circle().fill(NeoColor.coral.opacity(0.2)))
                    .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 1))
                Text(title)
                    .font(NeoFont.heading(18, weight: .bold))
                    .foregroundStyle(NeoColor.textPrimary(colorScheme))
                Text(message)
                    .font(NeoFont.body(13, weight: .medium))
                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 400)
                if let retryAction {
                    NeoButton("Retry", icon: "arrow.clockwise", color: NeoColor.electricYellow, action: retryAction)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
