import SwiftUI

extension View {
    /// Re-translates 350 ms after the text or a language changes; a newer change cancels the pending one.
    func autoTranslate(_ viewModel: TranslatorViewModel) -> some View {
        modifier(AutoTranslateModifier(viewModel: viewModel))
    }
}

private struct AutoTranslateModifier: ViewModifier {
    let viewModel: TranslatorViewModel

    private struct Trigger: Hashable {
        let text: String
        let sourceID: String?
        let targetID: String?
    }

    private var trigger: Trigger {
        Trigger(
            text: viewModel.inputText,
            sourceID: viewModel.sourceLanguage?.id,
            targetID: viewModel.targetLanguage?.id
        )
    }

    func body(content: Content) -> some View {
        content.task(id: trigger) {
            do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
            await viewModel.translate()
        }
    }
}
