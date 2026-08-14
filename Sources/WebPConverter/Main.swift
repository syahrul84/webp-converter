import Foundation

@main
enum Main {
    static func main() {
        // Hidden CLI mode: WebPConverter --convert <input> [output.webp] [quality 1-100 | lossless]
        let args = CommandLine.arguments
        if args.count >= 3, args[1] == "--convert" {
            runCLI(Array(args.dropFirst(2)))
            return
        }
        WebPConverterApp.main()
    }

    private static func runCLI(_ args: [String]) {
        let inputURL = URL(fileURLWithPath: args[0])
        let outputURL = args.count > 1
            ? URL(fileURLWithPath: args[1])
            : inputURL.deletingPathExtension().appendingPathExtension("webp")

        var quality: Float = 80
        var lossless = false
        if args.count > 2 {
            if args[2] == "lossless" { lossless = true }
            else if let q = Float(args[2]) { quality = q }
        }

        do {
            let data = try WebPEncoder.encodeFile(at: inputURL, quality: quality, lossless: lossless)
            try data.write(to: outputURL)
            print("\(inputURL.lastPathComponent) -> \(outputURL.path) (\(data.count) bytes)")
        } catch {
            fputs("error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
