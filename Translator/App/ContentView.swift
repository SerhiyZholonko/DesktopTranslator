import SwiftUI

struct ContentView: View {
    @Binding var selection: SidebarSection?
    let translator: TranslatorViewModel
    let history: HistoryViewModel

    var body: some View {
        NavigationSplitView {
            List(SidebarSection.allCases, selection: $selection) { section in
                Label(section.title, systemImage: section.systemImage).tag(section)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 190, max: 240)
        } detail: {
            switch selection ?? .translate {
            case .translate:
                TranslatorView(viewModel: translator)
            case .history:
                HistoryView(mode: .history, viewModel: history, onSelect: open)
            case .favorites:
                HistoryView(mode: .favorites, viewModel: history, onSelect: open)
            }
        }
    }

    private func open(_ record: TranslationRecord) {
        translator.apply(record)
        selection = .translate
    }
}

#Preview {
    @Previewable @State var selection: SidebarSection? = .translate
    ContentView(selection: $selection, translator: TranslatorViewModel(), history: HistoryViewModel())
}
