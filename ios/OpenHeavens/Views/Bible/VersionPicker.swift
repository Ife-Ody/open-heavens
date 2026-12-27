import SwiftUI

/// The Bible version sheet: each version as a cover tile with its publisher and full name,
/// the current one highlighted.
struct VersionPicker: View {
    @Environment(BibleState.self) private var bible
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var contentHeight: CGFloat = 400

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("Versions")
                    .font(.inter(20, weight: .semibold))
                    .foregroundStyle(Theme.foreground)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 12)
                    .padding(.top, 28)
                    .padding(.bottom, 12)

                ForEach(bible.store?.versions ?? []) { version in
                    let selected = version.code == settings.bibleVersion
                    Button {
                        settings.bibleVersion = version.code
                        dismiss()
                    } label: {
                        VersionRow(version: version, selected: selected)
                    }
                    .buttonStyle(VersionRowStyle(selected: selected))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
            // Size the sheet to its content so it opens at exactly the height it needs.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.background)
        .presentationDetents([.height(contentHeight)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
        .followsAppearance()
        .sensoryFeedback(.selection, trigger: settings.bibleVersion)
    }
}

private struct VersionRow: View {
    let version: BibleStore.Version
    let selected: Bool

    var body: some View {
        HStack(spacing: 16) {
            Text(version.shortName)
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.foreground)
                .frame(width: 64, height: 64)
                .background(Theme.foreground.opacity(selected ? 0 : 0.06), in: tileShape)
                .overlay(tileShape.stroke(Theme.foreground.opacity(selected ? 0.2 : 0), lineWidth: 1))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                if !version.caption.isEmpty {
                    Text(version.caption)
                        .font(.inter(12))
                        .foregroundStyle(Theme.mutedForeground)
                }
                Text(version.name)
                    .font(.inter(16, weight: .medium))
                    .foregroundStyle(Theme.foreground)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.foreground)
                    .accessibilityHidden(true)
            }
        }
        .padding(12)
    }

    private var tileShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
    }
}

/// The highlight tints with the foreground: `secondary` is all but invisible on the light background.
private struct VersionRowStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        configuration.label
            .background(Theme.foreground.opacity(configuration.isPressed ? 0.1 : selected ? 0.06 : 0), in: shape)
            .overlay(shape.stroke(Theme.foreground.opacity(selected ? 0.08 : 0), lineWidth: 1))
            .contentShape(shape)
            .animation(Motion.press, value: configuration.isPressed)
    }
}
