import SwiftUI

struct PrivacyView: View {
    @EnvironmentObject private var tunnel: TunnelManager
    @State private var confirmRemove = false

    var body: some View {
        ZStack {
            AspidaBackground(connected: tunnel.isConnected)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Privacy")
                        .font(.system(size: 34, weight: .bold))
                        .padding(.top, 12)
                    Text("Nothing about your traffic is stored. Not on this iPhone, not on the server.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))

                    VStack(spacing: 0) {
                        Toggle(isOn: Binding(
                            get: { tunnel.killSwitch },
                            set: { value in Task { await tunnel.setKillSwitch(value) } }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Kill switch").font(.headline)
                                Text("Blocks all traffic if the tunnel drops. Off by default during the beta.")
                                    .font(.footnote).foregroundStyle(.white.opacity(0.65))
                            }
                        }
                        .frame(minHeight: 64)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .aspidaGlass()

                    VStack(alignment: .leading, spacing: 14) {
                        promise("No analytics, crash reporting or ad identifiers in this app.", icon: "chart.bar.xaxis")
                        promise("No account, email or phone number needed.", icon: "person.crop.circle.badge.xmark")
                        promise("Keys stay on this device; only the public key is shared.", icon: "key")
                        promise("Tunnel logs are discarded, never written.", icon: "doc.text.magnifyingglass")
                        Link(destination: URL(string: "https://github.com/")!) {
                            Label("Read the source code", systemImage: "chevron.left.forwardslash.chevron.right")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .aspidaGlass()

                    if tunnel.hasServer {
                        Button(role: .destructive) {
                            confirmRemove = true
                        } label: {
                            Text("Remove server from this iPhone")
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.bordered)
                        .confirmationDialog("Remove \(tunnel.serverName ?? "this server")?", isPresented: $confirmRemove, titleVisibility: .visible) {
                            Button("Remove", role: .destructive) { Task { await tunnel.removeServer() } }
                        } message: {
                            Text("The VPN profile and its keys are deleted from this iPhone.")
                        }
                    }

                    Text("Aspida \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                }
                .padding(20)
            }
        }
    }

    private func promise(_ text: String, icon: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: icon).foregroundStyle(AspidaStyle.accent)
        }
    }
}
