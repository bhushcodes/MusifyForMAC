import SwiftUI

public struct NeoButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    let backgroundColor: Color
    let foregroundColor: Color
    let borderWidth: CGFloat
    let shadowOffset: CGFloat

    public init(
        backgroundColor: Color = NeoColor.electricYellow,
        foregroundColor: Color = NeoColor.black,
        borderWidth: CGFloat = 1,
        shadowOffset: CGFloat = 4
    ) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.borderWidth = borderWidth
        self.shadowOffset = shadowOffset
    }

    public func makeBody(configuration: Configuration) -> some View {
        let shape = Capsule()
        let isNeutral = (backgroundColor == NeoColor.white)
        let textCol = isNeutral ? NeoColor.textPrimary(colorScheme) : (colorScheme == .dark ? NeoColor.white : NeoColor.black)

        configuration.label
            .font(NeoFont.body(13, weight: .semibold))
            .foregroundStyle(isEnabled ? textCol : NeoColor.textSecondary(colorScheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if isEnabled {
                        shape.fill(backgroundColor.opacity(isNeutral ? (isHovered ? 0.25 : 0.14) : (isHovered ? 0.55 : 0.38)))
                    } else {
                        shape.fill(Color.gray.opacity(0.15))
                    }
                }
            }
            .clipShape(shape)
            .overlay(
                shape.stroke(
                    Color.white.opacity(isHovered ? 0.65 : 0.32),
                    lineWidth: 1
                )
            )
            .shadow(color: NeoColor.shadow(colorScheme), radius: isHovered ? 10 : 5, x: 0, y: isHovered ? 4 : 2)
            .scaleEffect(configuration.isPressed ? 0.96 : (isHovered ? 1.02 : 1.0))
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.16), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

public struct NeoButton: View {
    let title: String
    let icon: String?
    let color: Color
    let foregroundColor: Color
    let action: () -> Void

    public init(
        _ title: String,
        icon: String? = nil,
        color: Color = NeoColor.electricYellow,
        foregroundColor: Color = NeoColor.black,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.color = color
        self.foregroundColor = foregroundColor
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(title)
            }
        }
        .buttonStyle(NeoButtonStyle(backgroundColor: color, foregroundColor: foregroundColor))
        .accessibilityLabel(title)
    }
}

public struct NeoIconButton: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false
    @State private var isPressed = false

    let icon: String
    let size: CGFloat
    let color: Color
    let isSelected: Bool
    let accessibilityLabelText: String
    let action: () -> Void

    public init(
        icon: String,
        size: CGFloat = 34,
        color: Color = NeoColor.white,
        isSelected: Bool = false,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.size = size
        self.color = color
        self.isSelected = isSelected
        self.accessibilityLabelText = accessibilityLabel
        self.action = action
    }

    public var body: some View {
        let shape = Circle()
        let tint = isSelected ? NeoColor.electricYellow : color
        let isNeutral = (tint == NeoColor.white)

        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(isNeutral ? NeoColor.textPrimary(colorScheme) : (colorScheme == .dark ? NeoColor.white : NeoColor.black))
                .frame(width: size, height: size)
                .background {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(tint.opacity(isNeutral ? (isHovered ? 0.28 : 0.14) : (isHovered ? 0.55 : 0.38)))
                    }
                }
                .clipShape(shape)
                .overlay(shape.stroke(Color.white.opacity(isHovered ? 0.65 : 0.30), lineWidth: 1))
                .shadow(color: NeoColor.shadow(colorScheme), radius: isHovered ? 8 : 4, x: 0, y: 2)
                .scaleEffect(isPressed ? 0.93 : (isHovered ? 1.05 : 1.0))
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { isHovered = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel(accessibilityLabelText)
    }
}

public struct NeoToggle: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var isOn: Bool
    let label: String
    let activeColor: Color

    public init(_ label: String = "", isOn: Binding<Bool>, activeColor: Color = NeoColor.limeGreen) {
        self.label = label
        self._isOn = isOn
        self.activeColor = activeColor
    }

    public var body: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                isOn.toggle()
            }
        } label: {
            HStack(spacing: 10) {
                if !label.isEmpty {
                    Text(label)
                        .font(NeoFont.body(13, weight: .semibold))
                        .foregroundStyle(NeoColor.textPrimary(colorScheme))
                }
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? activeColor.opacity(0.65) : NeoColor.surface(colorScheme))
                        .background(Capsule().fill(.ultraThinMaterial))
                        .frame(width: 46, height: 26)
                        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                    Circle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .shadow(color: Color.black.opacity(0.2), radius: 3, x: 0, y: 1)
                        .padding(3)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label.isEmpty ? "Toggle" : label)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

public struct NeoSlider: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var value: Double
    let range: ClosedRange<Double>
    let accentColor: Color
    let onEditingChanged: ((Bool) -> Void)?

    @State private var isDragging = false

    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double> = 0...1,
        accentColor: Color = NeoColor.coral,
        onEditingChanged: ((Bool) -> Void)? = nil
    ) {
        self._value = value
        self.range = range
        self.accentColor = accentColor
        self.onEditingChanged = onEditingChanged
    }

    public var body: some View {
        GeometryReader { geo in
            let span = max(0.0001, range.upperBound - range.lowerBound)
            let progress = min(1, max(0, (value - range.lowerBound) / span))
            let width = max(1, geo.size.width)
            let fillWidth = width * progress

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(colorScheme == .dark ? 0.14 : 0.35))
                    .frame(height: 6)
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.5))

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [accentColor, NeoColor.electricYellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: fillWidth, height: 6)

                Circle()
                    .fill(Color.white)
                    .frame(width: isDragging ? 16 : 13, height: isDragging ? 16 : 13)
                    .shadow(color: Color.black.opacity(0.25), radius: 4, x: 0, y: 1)
                    .offset(x: max(0, min(width - 14, fillWidth - 7)))
            }
            .frame(height: 22)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !isDragging {
                            isDragging = true
                            onEditingChanged?(true)
                        }
                        let ratio = min(1, max(0, gesture.location.x / width))
                        value = range.lowerBound + ratio * span
                    }
                    .onEnded { _ in
                        isDragging = false
                        onEditingChanged?(false)
                    }
            )
        }
        .frame(height: 22)
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) * 0.05
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }
}

public struct NeoProgressBar: View {
    @Environment(\.colorScheme) private var colorScheme
    let progress: Double
    let color: Color
    let height: CGFloat

    public init(progress: Double, color: Color = NeoColor.limeGreen, height: CGFloat = 10) {
        self.progress = min(1, max(0, progress))
        self.color = color
        self.height = height
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.35))
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * progress)
            }
        }
        .frame(height: height)
    }
}

public struct NeoSegmentedControl<Option: Hashable>: View {
    @Environment(\.colorScheme) private var colorScheme
    let options: [(Option, String)]
    @Binding var selection: Option
    let activeColor: Color

    public init(options: [(Option, String)], selection: Binding<Option>, activeColor: Color = NeoColor.electricYellow) {
        self.options = options
        self._selection = selection
        self.activeColor = activeColor
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, item in
                let isSelected = item.0 == selection
                Button {
                    withAnimation(.easeOut(duration: 0.15)) {
                        selection = item.0
                    }
                } label: {
                    Text(item.1)
                        .font(NeoFont.body(12, weight: .semibold))
                        .foregroundStyle(isSelected ? (colorScheme == .dark ? NeoColor.white : NeoColor.black) : NeoColor.textSecondary(colorScheme))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(isSelected ? activeColor.opacity(0.45) : Color.clear)
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.white.opacity(0.45) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .neoSurface(borderWidth: 1, shadowOffset: 2, cornerRadius: 20)
    }
}

public struct NeoSearchField: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var text: String
    let placeholder: String
    let onSubmit: (() -> Void)?

    public init(_ placeholder: String = "Search songs, artists, albums...", text: Binding<String>, onSubmit: (() -> Void)? = nil) {
        self.placeholder = placeholder
        self._text = text
        self.onSubmit = onSubmit
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(NeoColor.textSecondary(colorScheme))
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(NeoFont.body(14, weight: .medium))
                .onSubmit {
                    onSubmit?()
                }
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(NeoColor.textSecondary(colorScheme))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .neoSurface(borderWidth: 1, shadowOffset: 3, cornerRadius: 16)
    }
}

public struct NeoTextField: View {
    @Environment(\.colorScheme) private var colorScheme
    let placeholder: String
    @Binding var text: String

    public init(_ placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }

    public var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(NeoFont.body(14, weight: .medium))
            .foregroundStyle(NeoColor.textPrimary(colorScheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .neoSurface(borderWidth: 1, shadowOffset: 2, cornerRadius: 12)
    }
}

public struct NeoBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let text: String
    let color: Color

    public init(_ text: String, color: Color = NeoColor.electricYellow) {
        self.text = text
        self.color = color
    }

    public var body: some View {
        Text(text.uppercased())
            .font(NeoFont.technical(10, weight: .bold))
            .foregroundStyle(colorScheme == .dark ? NeoColor.white : NeoColor.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.45)))
            .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
    }
}
