import SwiftUI

struct WebPConverterApp: App {
    var body: some Scene {
        Window("WebP Converter", id: "converter") {
            ConverterView()
                .frame(width: 760, height: 560)
        }
        .windowResizability(.contentSize)
    }
}
