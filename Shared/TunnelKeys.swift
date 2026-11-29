/// Keys shared between the app and the tunnel extension.
enum TunnelKeys {
    /// The wg-quick configuration text, stored in the VPN profile's provider configuration.
    /// Planned for v0.2: move the private key into the Keychain and reference it here instead.
    static let wgQuickConfig = "wgQuickConfig"
}
