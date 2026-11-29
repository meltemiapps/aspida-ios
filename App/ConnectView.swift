import SwiftUI
import NetworkExtension

struct ConnectView: View {
    @EnvironmentObject private var tunnel: TunnelManager
    @Binding var selection: AspidaTab

    var body: some View {
        ZStack {
            AspidaBackground(connected: tunnel.isConnected)

            VStack(spacing: 0) {
                header
                Spacer(minLength: 24)

                if tunnel.hasServer {
                    shieldButton
                    statusText.padding(.top, 36)
                    Spacer(minLength: 24)
                    serverCard
                } else if tunnel.isLoaded {
                    emptyState
                    Spacer()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "shield")
                .font(.system(size: 18, weight: .semibold))
            Text("Aspida")
                .font(.system(size: 17, weight: .semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .aspidaGlass(cornerRadius: 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var shieldButton: some View {
        Button {
            tunnel.toggle()
        } label: {
            Image(systemName: tunnel.isConnected ? "checkmark.shield" : "shield")
                .font(.system(size: 72, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 216, height: 216)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .aspidaGlassCircle(tint: tunnel.isConnected ? AspidaStyle.accent.opacity(0.6) : nil)
        .overlay {
            if tunnel.isBusy {
                ProgressView().controlSize(.large).offset(y: 140)
            }
        }
        .accessibilityLabel(tunnel.isConnected ? "Disconnect" : "Connect")
        .sensoryFeedback(.impact, trigger: tunnel.status)
    }

    private var statusText: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
            if let since = tunnel.connectedSince {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(Self.duration(from: since, to: context.date))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.72))
                }
            }
        }
        .multilineTextAlignment(.center)
    }

    private var serverCard: some View {
        VStack(spacing: 0) {
            Button {
                selection = .servers
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "server.rack")
                        .frame(width: 30, height: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tunnel.serverName ?? "Server").font(.headline)
                        Text(tunnel.serverEndpoint ?? "").font(.footnote).foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.6))
                }
                .frame(minHeight: 52)
            }
            .buttonStyle(.plain)

            Divider().overlay(.white.opacity(0.14))

            HStack(spacing: 12) {
                Image(systemName: "lock")
                Text("WireGuard · ChaCha20-Poly1305")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
                Text("No logs")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(AspidaStyle.accent.opacity(0.18), in: Capsule())
                    .foregroundStyle(AspidaStyle.accent)
            }
            .frame(minHeight: 50)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .aspidaGlass()
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "shield")
                .font(.system(size: 64, weight: .light))
            Text("Add your first server")
                .font(.title2.bold())
            Text("Use an Aspida invite, or import a WireGuard configuration from your own server.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
            Button("Add server") { selection = .servers }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .padding(28)
        .aspidaGlass()
    }

    private var title: String {
        switch tunnel.status {
        case .connected: return "Protected"
        case .connecting, .reasserting: return "Connecting…"
        case .disconnecting: return "Disconnecting…"
        default: return "Not connected"
        }
    }

    private var subtitle: String {
        tunnel.isConnected
            ? "Encrypted tunnel to \(tunnel.serverName ?? "your server")"
            : "Tap the shield to connect"
    }

    static func duration(from start: Date, to now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }
}
