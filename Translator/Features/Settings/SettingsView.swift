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
                Toggle("Translate on double ⌘C", isOn: Binding(
                    get: { viewModel.translateOnDoubleCopy },
                    set: { viewModel.setTranslateOnDoubleCopy($0) }
                ))
            } footer: {
                doubleCopyFooter
            }

            Section {
                Toggle("Translate on hover (⌥)", isOn: Binding(
                    get: { viewModel.translateOnHover },
                    set: { viewModel.setTranslateOnHover($0) }
                ))
            } footer: {
                hoverFooter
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
        .onAppear {
            viewModel.refreshLaunchAtLogin()
            viewModel.refreshAccessibility()
            viewModel.refreshScreenRecording()
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private extension SettingsView {
    @ViewBuilder
    var doubleCopyFooter: some View {
        if viewModel.doubleCopyNeedsPermission {
            Text("Allow Translator in Privacy & Security → Accessibility, then reopen this window.")
                .foregroundStyle(.orange)
        } else {
            Text("Select text in any app and press ⌘C twice to translate it.")
        }
    }

    @ViewBuilder
    var hoverFooter: some View {
        if viewModel.hoverNeedsScreenRecording {
            Text("Allow Translator in Privacy & Security → Screen Recording, then reopen this window.")
                .foregroundStyle(.orange)
        } else if viewModel.hoverNeedsAccessibility {
            Text("Allow Translator in Privacy & Security → Accessibility, then reopen this window.")
                .foregroundStyle(.orange)
        } else {
            Text("Hold ⌥ over text to translate its paragraph; double-tap ⌥ to translate one word.")
        }
    }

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
