import SwiftUI

struct VPNStatusCard: View {
    let status: VPNStatus
    let profileName: String?

    private var isConnected: Bool {
        status == .connected
    }

    private var statusSymbol: Symbol {
        isConnected ? .connected : .disconnected
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.transportName)
                .font(.subheadline.weight(.semibold))

            Label(status.title, systemImage: statusSymbol.rawValue)
                .font(.title2.bold())
                .foregroundStyle(isConnected ? Color.green : Color.primary)
                .accessibilityAddTraits(.updatesFrequently)

            Text(profileName ?? L10n.importHint)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 14))
    }

    private enum Symbol: String {
        case connected = "checkmark.circle.fill"
        case disconnected = "circle"
    }
}
