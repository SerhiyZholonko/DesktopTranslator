import SwiftUI

/// Content of the floating hover panel.
struct HoverTranslationView: View {
    let content: HoverPanelContent

    var body: some View {
        Group {
            switch content {
            case .loading:
                ProgressView().controlSize(.small)
            case .translation(let text):
                Text(text)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            case .message(let text):
                Text(text)
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(minWidth: 60, maxWidth: 420, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
