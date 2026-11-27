import SwiftUI
import UniformTypeIdentifiers

struct VPNView: View {
    private static let profileContentType = UTType(
        filenameExtension: VPNConfiguration.profileExtension
    ) ?? .plainText

    let viewModel: VPNViewModel

    @State private var showsProfileImporter = false

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Label(L10n.appName, systemImage: Symbol.brand.rawValue)
                .font(.title.bold())

            VPNStatusCard(status: viewModel.status, profileName: viewModel.profileName)

            HStack {
                Button(viewModel.connectionButtonTitle, action: toggleConnection)
                    .buttonStyle(.borderedProminent)
                    .disabled(!viewModel.canToggleConnection)

                Button(viewModel.importButtonTitle, action: showProfileImporter)
                    .disabled(!viewModel.canImportProfile)

                if viewModel.canRetryLoading {
                    Button(L10n.retry, action: retryLoading)
                }

                if viewModel.isPerformingOperation {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let error = viewModel.error {
                Label(error, systemImage: Symbol.error.rawValue)
                    .foregroundStyle(.red)
                    .font(.callout)
                    .textSelection(.enabled)
            }
        }
        .padding(24)
        .frame(width: 470, alignment: .leading)
        .frame(minHeight: 300)
        .task { await viewModel.load() }
        .fileImporter(
            isPresented: $showsProfileImporter,
            allowedContentTypes: [Self.profileContentType],
            onCompletion: importProfile
        )
    }

    private enum Symbol: String {
        case brand = "shield.lefthalf.filled"
        case error = "exclamationmark.circle"
    }
}

private extension VPNView {
    func toggleConnection() {
        Task { await viewModel.toggleConnection() }
    }

    func showProfileImporter() {
        showsProfileImporter = true
    }

    func retryLoading() {
        Task { await viewModel.load() }
    }

    func importProfile(_ result: Result<URL, any Error>) {
        Task { await viewModel.importProfile(result) }
    }
}
