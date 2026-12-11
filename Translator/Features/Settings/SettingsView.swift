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

            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { viewModel.launchAtLogin },
                    set: { viewModel.setLaunchAtLogin($0) }
                ))
            } footer: {
                launchAtLoginFooter
            }
        }
        .onAppear { viewModel.refreshLaunchAtLogin() }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private extension SettingsView {
    @ViewBuilder
    var launchAtLoginFooter: some View {
        if let message = viewModel.launchAtLoginError {
            Text(message).foregroundStyle(.red)
        } else if viewModel.launchAtLoginNeedsApproval {
            Text("Allow Translator in System Settings → General → Login Items.")
                .foregroundStyle(.orange)
        }
    }
}

#Preview {
    SettingsView(viewModel: SettingsViewModel())
}
