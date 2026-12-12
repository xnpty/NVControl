import NVControlCore
import SwiftUI

enum NVTheme {
    static let canvasBg = Color(white: 0.067)
    static let sidebarBg = Color(white: 0.093)
    static let surface = Color(white: 0.122)
    static let surfaceElevated = Color(white: 0.164)
    static let controlActive = Color(white: 0.235)
    static let hairline = Color.white.opacity(0.095)
    static let accent = Color(red: 118 / 255, green: 185 / 255, blue: 0)
    static let accentSoft = accent.opacity(0.12)
    static let onAccent = Color(white: 0.045)
    static let warning = Color(red: 1, green: 0.72, blue: 0.32)
    static let danger = Color(red: 1, green: 0.46, blue: 0.42)
    static let textPrimary = Color(white: 0.96)
    static let textSecondary = Color(white: 0.72)
    static let textTertiary = Color(white: 0.59)
}

struct ActionButtonStyle: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: primary ? .semibold : .medium))
            .padding(.horizontal, 12)
            .frame(minHeight: 28)
            .foregroundStyle(primary ? NVTheme.onAccent : NVTheme.textPrimary)
            .background(primary ? NVTheme.accent : NVTheme.surfaceElevated,
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.72 : 1)
    }
}

struct ProCard<Content: View>: View {
    var padding: CGFloat = 18
    let content: Content

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(NVTheme.surface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

struct ProGroupCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content

    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(NVTheme.textSecondary)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NVTheme.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 1)

            ProCard(padding: 0) {
                content
            }
        }
    }
}

enum PillTone {
    case neutral
    case positive
    case warning
    case danger

    var fg: Color {
        switch self {
        case .neutral: return NVTheme.textSecondary
        case .positive: return NVTheme.accent
        case .warning: return NVTheme.warning
        case .danger: return NVTheme.danger
        }
    }

    var bg: Color {
        switch self {
        case .neutral: return Color.white.opacity(0.065)
        case .positive: return NVTheme.accent.opacity(0.13)
        case .warning: return NVTheme.warning.opacity(0.13)
        case .danger: return NVTheme.danger.opacity(0.14)
        }
    }
}

struct StatusPill: View {
    let text: String
    var tone: PillTone = .neutral
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .foregroundStyle(tone.fg)
        .background(tone.bg, in: RoundedRectangle(cornerRadius: 4))
        .help(text)
    }
}

struct EffectTag: View {
    let effect: SettingEffect
    let l10n: L10n

    var body: some View {
        StatusPill(
            text: l10n.effectLabel(effect),
            tone: effect == .reboot ? .warning : .neutral
        )
    }
}

struct ProPillSelector: View {
    let options: [(id: String, label: String)]
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.id) { opt in
                let active = selection == opt.id
                Button {
                    selection = opt.id
                } label: {
                    Text(opt.label)
                        .font(.system(size: 11.5, weight: active ? .semibold : .regular))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(active ? NVTheme.textPrimary : NVTheme.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(active ? NVTheme.controlActive : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(3)
        .background(NVTheme.canvasBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(NVTheme.hairline, lineWidth: 1)
        )
    }
}

struct MetricReadout: View {
    let title: String
    let value: String?
    let unit: String
    let detail: String
    var color: Color = NVTheme.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(NVTheme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value ?? "—")
                    .font(.system(size: 28, weight: .medium).monospacedDigit())
                    .foregroundStyle(color)
                if value != nil {
                    Text(unit)
                        .font(.system(size: 14))
                        .foregroundStyle(NVTheme.textSecondary)
                }
            }
            Text(detail)
                .font(.system(size: 11.5).monospacedDigit())
                .foregroundStyle(NVTheme.textSecondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(height: 72)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct CapacityMeterBar: View {
    let title: String
    let valueLabel: String
    let fraction: Double
    let peakFraction: Double?
    var tint: Color = Color.white.opacity(0.62)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                    .font(.system(size: 12))
                    .foregroundStyle(NVTheme.textSecondary)
                Spacer()
                Text(valueLabel)
                    .fixedSize()
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(NVTheme.textPrimary)
            }

            GeometryReader { geo in
                let w = geo.size.width
                let clamped = max(min(fraction, 1.0), 0.0)
                let fillW = clamped * w
                let barColor = clamped >= 0.85 ? NVTheme.warning : tint
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.075))
                    Capsule()
                        .fill(barColor)
                        .frame(width: fillW)
                    if let peak = peakFraction, peak > 0.02 {
                        Rectangle()
                            .fill(Color.white.opacity(0.55))
                            .frame(width: 1.5, height: 9)
                            .offset(x: min(max(peak, 0), 1) * w - 0.75)
                    }
                }
            }
            .frame(height: 4)
        }
    }
}
