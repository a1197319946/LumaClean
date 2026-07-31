import SwiftUI

enum LumaStyle {
    static let pagePadding: CGFloat = 54
    static let sidebarWidth: CGFloat = 230
    static let cornerRadius: CGFloat = 14
    static let cobalt = Color(red: 0.05, green: 0.39, blue: 0.98)
    static let jade = Color(red: 0.19, green: 0.70, blue: 0.37)
    static let amber = Color(red: 0.96, green: 0.62, blue: 0.08)
    static let violet = Color(red: 0.55, green: 0.35, blue: 0.92)
}

extension Color {
    static var lumaCanvas: Color { Color(nsColor: .windowBackgroundColor) }
    static var lumaSidebar: Color { Color(nsColor: .underPageBackgroundColor) }
    static var lumaSecondarySurface: Color { Color(nsColor: .controlBackgroundColor) }
    static var lumaDivider: Color { Color(nsColor: .separatorColor) }
    static var lumaSecondaryText: Color { Color(nsColor: .secondaryLabelColor) }
}

struct PrimaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isEnabled ? Color.white : Color.white.opacity(0.6))
            .padding(.horizontal, 26)
            .padding(.vertical, 6)
            .frame(minWidth: 190, minHeight: 46)
            .background(isEnabled ? LumaStyle.cobalt.opacity(configuration.isPressed ? 0.76 : 1) : Color.gray.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .scaleEffect(configuration.isPressed && isEnabled ? 0.985 : 1)
    }
}

struct SecondaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(isEnabled ? LumaStyle.cobalt : Color.secondary)
            .padding(.horizontal, 18)
            .frame(minHeight: 46)
            .background(isEnabled ? LumaStyle.cobalt.opacity(configuration.isPressed ? 0.18 : 0.08) : Color.gray.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isEnabled ? LumaStyle.cobalt.opacity(0.3) : Color.clear, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed && isEnabled ? 0.985 : 1)
    }
}

struct SmallSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isEnabled ? Color.primary : Color.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .frame(minHeight: 28)
            .background(isEnabled ? Color.lumaSecondarySurface.opacity(configuration.isPressed ? 0.6 : 1) : Color.gray.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed && isEnabled ? 0.98 : 1)
    }
}
