import SwiftUI

struct SettingsView: View {
    let viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section {
                Toggle("Show in menu bar", isOn: Binding(
                    get: { viewModel.showInMenuBar },
                    set: { viewModel.setShowInMenuBar($0) }
                ))
                .disabled(!viewModel.isMenuBarToggleEnabled)

                Toggle("Show in Dock", isOn: Binding(
                    get: { viewModel.showInDock },
                    set: { viewModel.setShowInDock($0) }
                ))
                .disabled(!viewModel.isDockToggleEnabled)
            } footer: {
                Text("At least one must stay on so you can always open the app.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    SettingsView(viewModel: SettingsViewModel())
}
