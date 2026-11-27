import AppKit
import SwiftUI

struct VPNMenuBarExtra: Scene {
    @Environment(\.openWindow) private var openWindow

    let viewModel: VPNViewModel
    let windowID: String

    private var icon: Icon {
        viewModel.status == .connected ? .connected : .shield
    }

    var body: some Scene {
        MenuBarExtra(L10n.appName, systemImage: icon.rawValue) {
            Text(viewModel.status.title)

            Button(viewModel.connectionButtonTitle, action: toggleConnection)
                .disabled(!viewModel.canToggleConnection)

            Divider()

            Button(L10n.openMainWindow, action: showMainWindow)
        }
        .menuBarExtraStyle(.menu)
    }

    private enum Icon: String {
        case shield
        case connected = "checkmark.shield.fill"
    }
}

private extension VPNMenuBarExtra {
    func toggleConnection() {
        Task { await viewModel.toggleConnection() }
    }

    func showMainWindow() {
        openWindow(id: windowID)
        NSApplication.shared.activate()
    }
}
