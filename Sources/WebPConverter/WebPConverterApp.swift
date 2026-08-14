import SwiftUI

struct WebPConverterApp: App {
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("WebP Converter", id: "converter") {
            ConverterView()
                .frame(width: 760, height: 560)
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About WebP Converter") {
                    openWindow(id: "about")
                }
                Button("Check for Updates…") {
                    Task { await Updater.shared.check(userInitiated: true) }
                }
            }
        }

        Window("About WebP Converter", id: "about") {
            AboutView()
        }
        .windowResizability(.contentSize)
    }
}
