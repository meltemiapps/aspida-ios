import SwiftUI
import UniformTypeIdentifiers

/// Adds a server from an Aspida invite (coming with the Console), a pasted
/// WireGuard config, or a .conf file from Files, AirDrop or Mail.
struct AddServerView: View {
    @EnvironmentObject private var tunnel: TunnelManager
    @Binding var selection: AspidaTab

    enum Source: String, CaseIterable, Identifiable {
        case file = "Import file"
        case paste = "Paste config"
        case invite = "Invite code"
        var id: String { rawValue }
    }

    @State private var source: Source = .file
    @State private var name = "London"
    @State private var configText = ""
    @State private var importedFileName: String?
    @State private var showImporter = false
    @State private var saving = false
    @State private var validationMessage: String?

    private static let confType = UTType(filenameExtension: "conf") ?? .plainText

    var body: some View {
        ZStack {
            AspidaBackground(connected: false)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Add server")
                        .font(.system(size: 34, weight: .bold))
                        .padding(.top, 12)
                    Text("Connect to your Aspida network or to any standard WireGuard server you run or subscribe to.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))

                    Picker("Source", selection: $source) {
                        ForEach(Source.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Name", text: $name)
                            .textInputAutocapitalization(.words)
                            .padding(12)
                            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14))

                        switch source {
                        case .file: fileSection
                        case .paste: pasteSection
                        case .invite: inviteSection
                        }
                    }
                    .padding(16)
                    .aspidaGlass()

                    if let validationMessage {
                        Label(validationMessage, systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }

                    Button {
                        Task { await save() }
                    } label: {
                        Text(saving ? "Saving…" : "Add server")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(saving || source == .invite || configText.isEmpty || name.isEmpty)

                    if tunnel.hasServer {
                        Text("Adding a server replaces the current one. Multiple servers arrive in the next build.")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(20)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [Self.confType, .plainText, .data]) { result in
            handleImport(result)
        }
    }

    private var fileSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                showImporter = true
            } label: {
                Label(importedFileName ?? "Choose a .conf file", systemImage: "doc.badge.plus")
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            if let endpoint = WgQuickConfig.endpointDescription(configText) {
                Label("Valid WireGuard config · \(endpoint)", systemImage: "checkmark.seal")
                    .font(.footnote)
                    .foregroundStyle(AspidaStyle.accent)
            }
        }
    }

    private var pasteSection: some View {
        TextEditor(text: $configText)
            .font(.system(.footnote, design: .monospaced))
            .scrollContentBackground(.hidden)
            .frame(minHeight: 180)
            .padding(8)
            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14))
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
    }

    private var inviteSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Invite codes need the Aspida Console", systemImage: "hourglass")
                .font(.subheadline.weight(.semibold))
            Text("Until the Console is live, ask the server owner for a WireGuard config or QR code. They can create one with aspida-peer on the server.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                configText = try String(contentsOf: url, encoding: .utf8)
                importedFileName = url.lastPathComponent
                if name.isEmpty || name == "London" {
                    name = url.deletingPathExtension().lastPathComponent
                }
                validationMessage = nil
            } catch {
                validationMessage = "That file could not be read."
            }
        case .failure(let error):
            validationMessage = error.localizedDescription
        }
    }

    private func save() async {
        saving = true
        defer { saving = false }
        do {
            try await tunnel.install(name: name, wgQuickConfig: configText)
            validationMessage = nil
            configText = ""
            importedFileName = nil
            selection = .connect
        } catch {
            validationMessage = error.localizedDescription
        }
    }
}
