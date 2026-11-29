import Foundation
import WireGuardKit

/// Parses a standard wg-quick configuration (.conf) into a WireGuardKit TunnelConfiguration.
/// Shared by the app (validation on import) and the tunnel extension (on connect).
enum WgQuickConfig {

    enum ParseError: LocalizedError {
        case invalidLine(String)
        case missingInterface
        case invalidPrivateKey
        case invalidPublicKey
        case invalidValue(field: String, value: String)
        case noPeers

        var errorDescription: String? {
            switch self {
            case .invalidLine(let line): return "This line could not be read: \(line)"
            case .missingInterface: return "The configuration has no [Interface] section."
            case .invalidPrivateKey: return "The private key is missing or invalid."
            case .invalidPublicKey: return "A server public key is missing or invalid."
            case .invalidValue(let field, let value): return "\(field) has an invalid value: \(value)"
            case .noPeers: return "The configuration has no [Peer] (server) section."
            }
        }
    }

    static func parse(_ text: String, name: String) throws -> TunnelConfiguration {
        var section = ""
        var fields: [String: String] = [:]
        var interface: InterfaceConfiguration?
        var peers: [PeerConfiguration] = []

        func flush() throws {
            switch section {
            case "interface": interface = try makeInterface(fields)
            case "peer": peers.append(try makePeer(fields))
            default: break
            }
            fields = [:]
        }

        for rawLine in text.split(whereSeparator: \.isNewline) {
            let withoutComment = rawLine.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
            let line = withoutComment.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }

            if line.hasPrefix("[") && line.hasSuffix("]") {
                try flush()
                section = line.dropFirst().dropLast().trimmingCharacters(in: .whitespaces).lowercased()
                continue
            }

            let parts = line.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { throw ParseError.invalidLine(line) }
            let key = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
            let value = parts[1].trimmingCharacters(in: .whitespaces)
            // Repeated keys (e.g. several AllowedIPs lines) are joined into one list.
            if let existing = fields[key] {
                fields[key] = existing + "," + value
            } else {
                fields[key] = value
            }
        }
        try flush()

        guard let interface else { throw ParseError.missingInterface }
        guard !peers.isEmpty else { throw ParseError.noPeers }
        return TunnelConfiguration(name: name, interface: interface, peers: peers)
    }

    /// The server endpoint of the first peer, for display.
    static func endpointDescription(_ text: String) -> String? {
        guard let config = try? parse(text, name: "check") else { return nil }
        return config.peers.first?.endpoint?.stringRepresentation
    }

    private static func list(_ value: String?) -> [String] {
        (value ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private static func makeInterface(_ fields: [String: String]) throws -> InterfaceConfiguration {
        guard let keyText = fields["privatekey"], let key = PrivateKey(base64Key: keyText) else {
            throw ParseError.invalidPrivateKey
        }
        var interface = InterfaceConfiguration(privateKey: key)
        interface.addresses = try list(fields["address"]).map { item in
            guard let range = IPAddressRange(from: item) else {
                throw ParseError.invalidValue(field: "Address", value: item)
            }
            return range
        }
        interface.dns = list(fields["dns"]).compactMap { DNSServer(from: $0) }
        if let port = fields["listenport"] {
            guard let value = UInt16(port) else { throw ParseError.invalidValue(field: "ListenPort", value: port) }
            interface.listenPort = value
        }
        if let mtu = fields["mtu"] {
            guard let value = UInt16(mtu) else { throw ParseError.invalidValue(field: "MTU", value: mtu) }
            interface.mtu = value
        }
        return interface
    }

    private static func makePeer(_ fields: [String: String]) throws -> PeerConfiguration {
        guard let keyText = fields["publickey"], let key = PublicKey(base64Key: keyText) else {
            throw ParseError.invalidPublicKey
        }
        var peer = PeerConfiguration(publicKey: key)
        if let psk = fields["presharedkey"] {
            guard let value = PreSharedKey(base64Key: psk) else { throw ParseError.invalidValue(field: "PresharedKey", value: "…") }
            peer.preSharedKey = value
        }
        peer.allowedIPs = try list(fields["allowedips"]).map { item in
            guard let range = IPAddressRange(from: item) else {
                throw ParseError.invalidValue(field: "AllowedIPs", value: item)
            }
            return range
        }
        if let endpointText = fields["endpoint"] {
            guard let endpoint = Endpoint(from: endpointText) else {
                throw ParseError.invalidValue(field: "Endpoint", value: endpointText)
            }
            peer.endpoint = endpoint
        }
        if let keepalive = fields["persistentkeepalive"] {
            guard let value = UInt16(keepalive) else { throw ParseError.invalidValue(field: "PersistentKeepalive", value: keepalive) }
            peer.persistentKeepAlive = value
        }
        return peer
    }
}
