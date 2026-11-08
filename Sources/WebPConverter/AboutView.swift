import SwiftUI

struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)

            Text("WebP Converter")
                .font(.title2.bold())
            Text("Version \(version)")
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("Convert images to WebP — fast, private, 100% local.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .padding(.top, 2)

            Text("© 2026 GIN Labs · WebP encoding by Google libwebp (BSD)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.top, 6)
        }
        .padding(24)
        .frame(width: 360)
    }
}
