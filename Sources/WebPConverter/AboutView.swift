import SwiftUI

struct AboutView: View {
    @ObservedObject private var updater = Updater.shared
    @AppStorage("autoCheckUpdates") private var autoCheckUpdates = true

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)

            Text("WebP Converter")
                .font(.title2.bold())
            Text("Version \(updater.currentVersion)")
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("Convert images to WebP — fast, private, 100% local.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .padding(.top, 2)

            HStack(spacing: 10) {
                Button {
                    NSWorkspace.shared.open(URL(string: "https://ko-fi.com/syahrul84")!)
                } label: {
                    Label("Send Me a Tip", systemImage: "cup.and.saucer.fill")
                }

                Button {
                    NSWorkspace.shared.open(Updater.repoURL)
                } label: {
                    Label("Star on GitHub", systemImage: "star.fill")
                }
            }
            .padding(.top, 6)

            Divider()
                .padding(.vertical, 4)

            HStack {
                Button("Check for Updates…") {
                    Task { await updater.check(userInitiated: true) }
                }
                .disabled(updater.state == .checking || updater.state == .downloading)

                if updater.state == .checking || updater.state == .downloading {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            Toggle("Check for updates automatically", isOn: $autoCheckUpdates)
                .toggleStyle(.checkbox)
                .font(.callout)

            Text("© 2026 Syahrul · WebP encoding by Google libwebp (BSD)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.top, 6)
        }
        .padding(24)
        .frame(width: 360)
    }
}
