import AppKit
import SwiftUI

struct HistoryView: View {
    enum Mode {
        case history
        case favorites
    }

    let mode: Mode
    @Bindable var viewModel: HistoryViewModel
    let onSelect: (TranslationRecord) -> Void

    @State private var isConfirmingClear = false

    var body: some View {
        content
            .navigationTitle(mode == .history ? LocalizedStringKey("History") : LocalizedStringKey("Favorites"))
            .toolbar {
                if mode == .history {
                    ToolbarItem {
                        Button("Clear History", systemImage: "trash") { isConfirmingClear = true }
                            .disabled(viewModel.records.allSatisfy(\.isFavorite))
                            .help("Remove everything except favorites")
                    }
                }
            }
            .confirmationDialog("Clear history?", isPresented: $isConfirmingClear) {
                Button("Clear History", role: .destructive) { viewModel.clearHistory() }
            } message: {
                Text("Favorites are kept. This cannot be undone.")
            }
            .alert("Something went wrong", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .task { viewModel.load() }
    }

    // MARK: - Content
    private var records: [TranslationRecord] {
        mode == .history ? viewModel.records : viewModel.favorites
    }

    @ViewBuilder
    private var content: some View {
        if records.isEmpty {
            emptyState
        } else {
            List(records) { record in
                HistoryRow(
                    record: record,
                    onToggleFavorite: { viewModel.toggleFavorite(record) },
                    onDelete: { viewModel.delete(record) }
                )
                .contentShape(Rectangle())
                .onTapGesture { onSelect(record) }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        switch mode {
        case .history:
            ContentUnavailableView(
                "No translations yet",
                systemImage: "clock",
                description: Text("Your translations will appear here.")
            )
        case .favorites:
            ContentUnavailableView(
                "No favorites",
                systemImage: "star",
                description: Text("Tap the star on a translation to keep it here.")
            )
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

// MARK: - Row
private struct HistoryRow: View {
    let record: TranslationRecord
    let onToggleFavorite: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(record.sourceText).lineLimit(2)
                Text(record.translatedText).lineLimit(2).foregroundStyle(.secondary)
                Text("\(record.sourceLanguage.displayName) → \(record.targetLanguage.displayName) · \(dateText)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 8)
            Button(action: onToggleFavorite) {
                Image(systemName: record.isFavorite ? "star.fill" : "star")
                    .foregroundStyle(record.isFavorite ? Color.yellow : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(record.isFavorite
                  ? LocalizedStringKey("Remove from favorites")
                  : LocalizedStringKey("Add to favorites"))
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button("Copy Translation", systemImage: "doc.on.doc") {
                NSPasteboard.general.copy(record.translatedText)
            }
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }

    private var dateText: String {
        record.date.formatted(date: .abbreviated, time: .shortened)
    }
}
