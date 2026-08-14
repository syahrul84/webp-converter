import AppKit
import Foundation

/// Checks GitHub Releases for new versions and self-updates the app.
/// Latest release = https://api.github.com/repos/<repo>/releases/latest,
/// compared against CFBundleShortVersionString; the release's .zip asset
/// is downloaded, unpacked, swapped in place of the running app, relaunched.
@MainActor
final class Updater: ObservableObject {
    static let shared = Updater()
    static let repo = "syahrul84/webp-converter"
    static let repoURL = URL(string: "https://github.com/syahrul84/webp-converter")!

    struct Release {
        let version: String
        let notes: String
        let zipURL: URL
    }

    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available
        case downloading
        case failed(String)
    }

    @Published var state: State = .idle
    @Published var latest: Release?
    /// Set when a check the user asked for (menu/About) finishes — drives the alert.
    @Published var showResult = false

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    // MARK: - Checking

    /// Silent launch check (only surfaces UI if an update exists).
    func autoCheck() async {
        guard UserDefaults.standard.object(forKey: "autoCheckUpdates") == nil
            || UserDefaults.standard.bool(forKey: "autoCheckUpdates") else { return }
        await check(userInitiated: false)
    }

    func check(userInitiated: Bool) async {
        guard state != .checking && state != .downloading else { return }
        state = .checking
        do {
            let release = try await fetchLatestRelease()
            latest = release
            if Self.isVersion(release.version, newerThan: currentVersion) {
                state = .available
                showResult = true
            } else {
                state = .upToDate
                showResult = userInitiated
            }
        } catch {
            state = .failed(error.localizedDescription)
            showResult = userInitiated
        }
    }

    private func fetchLatestRelease() async throws -> Release {
        struct APIRelease: Decodable {
            struct Asset: Decodable {
                let name: String
                let browser_download_url: String
            }
            let tag_name: String
            let body: String?
            let assets: [Asset]
        }

        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw NSError(domain: "Updater", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "No releases found (or GitHub is unreachable).",
            ])
        }
        let release = try JSONDecoder().decode(APIRelease.self, from: data)
        guard let zip = release.assets.first(where: { $0.name.hasSuffix(".zip") }),
              let zipURL = URL(string: zip.browser_download_url) else {
            throw NSError(domain: "Updater", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "The latest release has no downloadable .zip.",
            ])
        }
        let version = release.tag_name.hasPrefix("v")
            ? String(release.tag_name.dropFirst())
            : release.tag_name
        return Release(version: version, notes: release.body ?? "", zipURL: zipURL)
    }

    static func isVersion(_ a: String, newerThan b: String) -> Bool {
        let av = a.split(separator: ".").map { Int($0) ?? 0 }
        let bv = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(av.count, bv.count) {
            let x = i < av.count ? av[i] : 0
            let y = i < bv.count ? bv[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    // MARK: - Installing

    func installLatest() async {
        guard let release = latest, state != .downloading else { return }
        state = .downloading
        do {
            try await downloadAndInstall(release)
            // downloadAndInstall relaunches; we only get here on failure paths.
        } catch {
            state = .failed(error.localizedDescription)
            showResult = true
        }
    }

    private func downloadAndInstall(_ release: Release) async throws {
        let (tempZip, _) = try await URLSession.shared.download(from: release.zipURL)

        let workDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("WebPConverterUpdate-\(release.version)")
        try? FileManager.default.removeItem(at: workDir)
        try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)

        // Unpack with ditto (preserves signatures and symlinks).
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unzip.arguments = ["-xk", tempZip.path, workDir.path]
        try unzip.run()
        unzip.waitUntilExit()
        guard unzip.terminationStatus == 0 else {
            throw NSError(domain: "Updater", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Could not unpack the update.",
            ])
        }

        guard let newApp = try FileManager.default
            .contentsOfDirectory(at: workDir, includingPropertiesForKeys: nil)
            .first(where: { $0.pathExtension == "app" }) else {
            throw NSError(domain: "Updater", code: 4, userInfo: [
                NSLocalizedDescriptionKey: "The update did not contain an app.",
            ])
        }

        let currentApp = Bundle.main.bundleURL

        // Swap after this process exits, then relaunch.
        let script = """
        while /bin/kill -0 \(ProcessInfo.processInfo.processIdentifier) 2>/dev/null; do /bin/sleep 0.2; done
        /bin/rm -rf "\(currentApp.path)"
        /bin/mv "\(newApp.path)" "\(currentApp.path)"
        /usr/bin/open "\(currentApp.path)"
        """
        let swapper = Process()
        swapper.executableURL = URL(fileURLWithPath: "/bin/sh")
        swapper.arguments = ["-c", script]
        try swapper.run()

        NSApp.terminate(nil)
    }
}
