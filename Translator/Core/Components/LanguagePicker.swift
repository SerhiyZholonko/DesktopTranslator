import SwiftUI

struct LanguagePicker: View {
    let title: LocalizedStringKey
    let languages: [TranslationLanguage]
    /// When set, a "nil" choice is offered with this label (used for source auto-detection).
    var autoLabel: LocalizedStringKey?
    @Binding var selection: TranslationLanguage?

    var body: some View {
        Picker(title, selection: $selection) {
            if let autoLabel {
                Text(autoLabel).tag(TranslationLanguage?.none)
                Divider()
            }
            ForEach(languages) { language in
                Text(language.displayName).tag(TranslationLanguage?.some(language))
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(minWidth: 160)
    }
}
