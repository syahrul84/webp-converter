import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct ConversionItem: Identifiable {
    enum Status: Equatable {
        case pending
        case converting
        case done(outputURL: URL, inputBytes: Int64, outputBytes: Int64)
        case failed(String)
    }

    let id = UUID()
    let url: URL
    var status: Status = .pending

    var fileName: String { url.lastPathComponent }
}

enum OutputDestination: Hashable {
    case sameFolder
    case custom(URL)
}

@MainActor
final class ConverterModel: ObservableObject {
    @Published var items: [ConversionItem] = []
    @Published var quality: Double = 80
    @Published var lossless: Bool = false
    @Published var destination: OutputDestination = .sameFolder
    @Published var isConverting: Bool = false

    private var currentTask: Task<Void, Never>?

    var pendingCount: Int {
        items.filter { $0.status == .pending }.count
    }

    var completedSummary: (count: Int, inBytes: Int64, outBytes: Int64) {
        var count = 0
        var inBytes: Int64 = 0
        var outBytes: Int64 = 0
        for item in items {
            if case .done(_, let i, let o) = item.status {
                count += 1
                inBytes += i
                outBytes += o
            }
        }
        return (count, inBytes, outBytes)
    }

    // MARK: - Adding files

    func add(urls: [URL]) {
        var found: [URL] = []
        for url in urls {
            collectImages(at: url, into: &found)
        }
        let existing = Set(items.map(\.url))
        for url in found where !existing.contains(url) {
            items.append(ConversionItem(url: url))
        }
    }

    private func collectImages(at url: URL, into result: inout [URL]) {
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDirectory) else { return }

        if isDirectory.boolValue {
            guard let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey]) else { return }
            for case let child as URL in enumerator where Self.isImageFile(child) {
                result.append(child)
            }
        } else if Self.isImageFile(url) {
            result.append(url)
        }
    }

    static func isImageFile(_ url: URL) -> Bool {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return false }
        return type.conforms(to: .image)
    }

    func remove(_ item: ConversionItem) {
        guard item.status != .converting else { return }
        items.removeAll { $0.id == item.id }
    }

    func clearFinished() {
        items.removeAll {
            if case .done = $0.status { return true }
            return false
        }
    }

    func removeAll() {
        guard !isConverting else { return }
        items.removeAll()
    }

    // MARK: - Conversion

    func convertAll() {
        guard !isConverting else { return }
        isConverting = true
        // Slider is continuous; round so the encode matches the displayed whole number.
        let quality = Float(self.quality.rounded())
        let lossless = self.lossless
        let destination = self.destination

        currentTask = Task {
            // Track by ID: rows can be removed from the list while a batch is running.
            let ids = items.map(\.id)
            for id in ids {
                guard !Task.isCancelled else { break }
                guard let index = items.firstIndex(where: { $0.id == id }),
                      items[index].status == .pending else { continue }
                items[index].status = .converting
                let inputURL = items[index].url

                let result: ConversionItem.Status = await Task.detached(priority: .userInitiated) {
                    Self.convert(inputURL: inputURL, quality: quality, lossless: lossless, destination: destination)
                }.value

                if let index = items.firstIndex(where: { $0.id == id }) {
                    items[index].status = result
                }
            }
            isConverting = false
        }
    }

    func cancel() {
        currentTask?.cancel()
        for index in items.indices where items[index].status == .converting {
            items[index].status = .pending
        }
        isConverting = false
    }

    nonisolated private static func convert(
        inputURL: URL, quality: Float, lossless: Bool, destination: OutputDestination
    ) -> ConversionItem.Status {
        do {
            let data = try WebPEncoder.encodeFile(at: inputURL, quality: quality, lossless: lossless)

            let directory: URL
            switch destination {
            case .sameFolder: directory = inputURL.deletingLastPathComponent()
            case .custom(let dir): directory = dir
            }

            let outputURL = availableURL(
                in: directory,
                baseName: inputURL.deletingPathExtension().lastPathComponent
            )
            try data.write(to: outputURL)

            let inputBytes = (try? inputURL.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init) ?? 0
            return .done(outputURL: outputURL, inputBytes: inputBytes, outputBytes: Int64(data.count))
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// name.webp, or name-1.webp, name-2.webp… if taken (never overwrites).
    nonisolated private static func availableURL(in directory: URL, baseName: String) -> URL {
        let fm = FileManager.default
        var candidate = directory.appendingPathComponent(baseName).appendingPathExtension("webp")
        var counter = 1
        while fm.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(baseName)-\(counter)").appendingPathExtension("webp")
            counter += 1
        }
        return candidate
    }
}

func formatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
