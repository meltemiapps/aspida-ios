import SwiftUI

@main
struct AspidaApp: App {
    @StateObject private var tunnel = TunnelManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(tunnel)
                .preferredColorScheme(.dark)
                .tint(AspidaStyle.accent)
        }
    }
}

enum AspidaTab: Hashable {
    case connect, servers, privacy
}

struct RootView: View {
    @EnvironmentObject private var tunnel: TunnelManager
    @State private var selection: AspidaTab = .connect

    var body: some View {
        TabView(selection: $selection) {
            Tab("Connect", systemImage: "shield.lefthalf.filled", value: AspidaTab.connect) {
                ConnectView(selection: $selection)
            }
            Tab("Servers", systemImage: "server.rack", value: AspidaTab.servers) {
                AddServerView(selection: $selection)
            }
            Tab("Privacy", systemImage: "eye.slash", value: AspidaTab.privacy) {
                PrivacyView()
            }
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { tunnel.lastError != nil },
            set: { if !$0 { tunnel.lastError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(tunnel.lastError ?? "")
        }
    }
}
