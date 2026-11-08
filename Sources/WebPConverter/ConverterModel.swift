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

                let encoded: Result<Data, Error> = await Task.detached(priority: .userInitiated) {
                    Result { try WebPEncoder.encodeFile(at: inputURL, quality: quality, lossless: lossless) }
                }.value

                let result: ConversionItem.Status
                switch encoded {
                case .failure(let error):
                    result = .failed(error.localizedDescription)
                case .success(let data):
                    result = save(data, for: inputURL, destination: destination)
                }

                if let index = items.firstIndex(where: { $0.id == id }) {
                    items[index].status = result
                }
            }
            isConverting = false
        }
    }

    /// Writes the WebP data. The App Sandbox only lets the app write where the user has
    /// granted access: a dropped or chosen folder, or the folder picked in "Choose folder…".
    /// A single dropped file does not grant its folder, so on the first refused write the
    /// app asks once for that folder and tries again.
    private func save(_ data: Data, for inputURL: URL, destination: OutputDestination) -> ConversionItem.Status {
        let directory: URL
        switch destination {
        case .sameFolder: directory = inputURL.deletingLastPathComponent()
        case .custom(let dir): directory = dir
        }
        let baseName = inputURL.deletingPathExtension().lastPathComponent
        let inputBytes = (try? inputURL.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init) ?? 0

        func write() throws -> URL {
            let outputURL = Self.availableURL(in: directory, baseName: baseName)
            try data.write(to: outputURL)
            return outputURL
        }

        do {
            let outputURL = try write()
            return .done(outputURL: outputURL, inputBytes: inputBytes, outputBytes: Int64(data.count))
        } catch where Self.isPermissionError(error) {
            guard requestAccess(to: directory) else {
                return .failed("No permission to save in “\(directory.lastPathComponent)”. Choose a save folder instead.")
            }
            do {
                let outputURL = try write()
                return .done(outputURL: outputURL, inputBytes: inputBytes, outputBytes: Int64(data.count))
            } catch {
                return .failed(error.localizedDescription)
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Folders the user already granted in this session, so each is asked for only once.
    private var grantedDirectories: [URL] = []
    /// Folders the user declined in this session, so a batch doesn't ask again for each file.
    private var declinedDirectories: Set<URL> = []

    private func requestAccess(to directory: URL) -> Bool {
        let dir = directory.standardizedFileURL
        if grantedDirectories.contains(where: { dir.path.hasPrefix($0.path) }) { return true }
        if declinedDirectories.contains(dir) { return false }

        let panel = NSOpenPanel()
        panel.directoryURL = dir
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = "To save the WebP files next to the originals, WebP Converter needs your permission for “\(dir.lastPathComponent)”. Click Allow."
        panel.prompt = "Allow"

        guard panel.runModal() == .OK, let granted = panel.url?.standardizedFileURL,
              dir.path.hasPrefix(granted.path) else {
            declinedDirectories.insert(dir)
            return false
        }
        grantedDirectories.append(granted)
        return true
    }

    nonisolated private static func isPermissionError(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain, ns.code == NSFileWriteNoPermissionError { return true }
        if let posix = ns.userInfo[NSUnderlyingErrorKey] as? NSError, posix.domain == NSPOSIXErrorDomain,
           posix.code == Int(EPERM) || posix.code == Int(EACCES) { return true }
        return false
    }

    func cancel() {
        currentTask?.cancel()
        for index in items.indices where items[index].status == .converting {
            items[index].status = .pending
        }
        isConverting = false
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
