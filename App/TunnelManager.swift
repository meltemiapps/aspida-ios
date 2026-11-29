import Foundation
import NetworkExtension

/// Owns the single Aspida VPN profile in iOS Settings and exposes its state to the UI.
@MainActor
final class TunnelManager: ObservableObject {

    @Published private(set) var status: NEVPNStatus = .invalid
    @Published private(set) var serverName: String?
    @Published private(set) var serverEndpoint: String?
    @Published private(set) var connectedSince: Date?
    @Published private(set) var killSwitch = false
    @Published private(set) var isLoaded = false
    @Published var lastError: String?

    private var manager: NETunnelProviderManager?
    private var statusObserver: NSObjectProtocol?

    private var tunnelBundleIdentifier: String {
        (Bundle.main.bundleIdentifier ?? "aspida") + ".tunnel"
    }

    var hasServer: Bool { manager != nil }
    var isConnected: Bool { status == .connected }
    var isBusy: Bool { status == .connecting || status == .disconnecting || status == .reasserting }

    init() {
        Task { await load() }
    }

    func load() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            manager = managers.first
            observeStatus()
            refresh()
        } catch {
            lastError = error.localizedDescription
        }
        isLoaded = true
    }

    /// Validates a wg-quick config and saves it as the Aspida VPN profile.
    /// iOS shows its own "Add VPN Configurations" prompt the first time.
    func install(name: String, wgQuickConfig: String) async throws {
        let parsed = try WgQuickConfig.parse(wgQuickConfig, name: name)

        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = tunnelBundleIdentifier
        proto.serverAddress = parsed.peers.first?.endpoint?.stringRepresentation ?? "Aspida"
        proto.providerConfiguration = [TunnelKeys.wgQuickConfig: wgQuickConfig]
        proto.includeAllNetworks = killSwitch

        let target = manager ?? NETunnelProviderManager()
        target.protocolConfiguration = proto
        target.localizedDescription = name
        target.isEnabled = true

        try await target.saveToPreferences()
        try await target.loadFromPreferences()
        manager = target
        observeStatus()
        refresh()
    }

    func toggle() {
        isConnected || isBusy ? disconnect() : connect()
    }

    func connect() {
        guard let manager else { return }
        Task {
            do {
                if !manager.isEnabled {
                    manager.isEnabled = true
                    try await manager.saveToPreferences()
                    try await manager.loadFromPreferences()
                }
                try manager.connection.startVPNTunnel()
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
    }

    func setKillSwitch(_ on: Bool) async {
        guard let manager, let proto = manager.protocolConfiguration as? NETunnelProviderProtocol else {
            killSwitch = on
            return
        }
        proto.includeAllNetworks = on
        manager.protocolConfiguration = proto
        do {
            try await manager.saveToPreferences()
            try await manager.loadFromPreferences()
            killSwitch = on
        } catch {
            lastError = error.localizedDescription
        }
    }

    func removeServer() async {
        guard let manager else { return }
        manager.connection.stopVPNTunnel()
        do {
            try await manager.removeFromPreferences()
        } catch {
            lastError = error.localizedDescription
        }
        self.manager = nil
        refresh()
    }

    private func observeStatus() {
        if let statusObserver {
            NotificationCenter.default.removeObserver(statusObserver)
        }
        guard let connection = manager?.connection else { return }
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: connection, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    private func refresh() {
        let proto = manager?.protocolConfiguration as? NETunnelProviderProtocol
        status = manager?.connection.status ?? .invalid
        connectedSince = status == .connected ? manager?.connection.connectedDate : nil
        serverName = manager?.localizedDescription
        serverEndpoint = proto?.serverAddress
        killSwitch = proto?.includeAllNetworks ?? killSwitch
    }
}
