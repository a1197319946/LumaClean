import SwiftUI

extension View {
    @ViewBuilder
    func lumaGroupedFormStyle() -> some View {
        if #available(macOS 13.0, *) {
            formStyle(.grouped)
        } else {
            self
        }
    }

    @ViewBuilder
    func lumaHiddenScrollBackground() -> some View {
        if #available(macOS 13.0, *) {
            scrollContentBackground(.hidden)
        } else {
            self
        }
    }

    @ViewBuilder
    func lumaPulseSymbol(repeating: Bool = false) -> some View {
        if #available(macOS 14.0, *) {
            if repeating {
                symbolEffect(.pulse, options: .repeating)
            } else {
                symbolEffect(.pulse)
            }
        } else {
            self
        }
    }
}

struct LumaUnavailableView: View {
    let title: String
    let systemImage: String
    let description: String

    init(_ title: String, systemImage: String, description: String) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        Group {
            if #available(macOS 14.0, *) {
                ContentUnavailableView(
                    title,
                    systemImage: systemImage,
                    description: Text(description)
                )
            } else {
                VStack(spacing: 12) {
                    Image(systemName: systemImage)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(LumaStyle.violet)
                    Text(title)
                        .font(.title3.weight(.semibold))
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .padding(32)
            }
        }
    }
}
