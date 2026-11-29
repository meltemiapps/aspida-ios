import NetworkExtension
import WireGuardKit

/// The VPN tunnel itself. Runs in its own process, started by iOS when the user connects.
/// WireGuard log output is discarded: Aspida keeps no logs on the device either.
final class PacketTunnelProvider: NEPacketTunnelProvider {

    enum TunnelError: LocalizedError {
        case missingConfiguration
        var errorDescription: String? { "The VPN configuration is missing or invalid. Add the server again." }
    }

    private lazy var adapter = WireGuardAdapter(with: self) { _, _ in
        // Intentionally empty: no tunnel logs are written.
    }

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        guard
            let proto = protocolConfiguration as? NETunnelProviderProtocol,
            let text = proto.providerConfiguration?[TunnelKeys.wgQuickConfig] as? String,
            let configuration = try? WgQuickConfig.parse(text, name: "Aspida")
        else {
            completionHandler(TunnelError.missingConfiguration)
            return
        }

        adapter.start(tunnelConfiguration: configuration) { adapterError in
            completionHandler(adapterError)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        adapter.stop { _ in
            completionHandler()
        }
    }
}
