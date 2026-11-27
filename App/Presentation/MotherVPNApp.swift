import SwiftUI

@main
struct MotherVPNApp: App {
    private static let windowID = "main"

    @State private var viewModel: VPNViewModel

    init() {
        let repository = NetworkExtensionVPNRepository()
        let profileReader = ConfigurationFileReader()
        let viewModel = VPNViewModel(
            monitorVPN: MonitorVPNUseCaseImp(repository: repository),
            importVPNProfile: ImportVPNProfileUseCaseImp(repository: repository, profileReader: profileReader),
            controlVPN: ControlVPNUseCaseImp(repository: repository)
        )
        _viewModel = State(initialValue: viewModel)
    }

    var body: some Scene {
        Window(L10n.appName, id: Self.windowID) {
            VPNView(viewModel: viewModel)
        }
        .defaultSize(width: 470, height: 340)
        .windowResizability(.contentSize)

        VPNMenuBarExtra(viewModel: viewModel, windowID: Self.windowID)
    }
}
