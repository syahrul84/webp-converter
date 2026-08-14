import SwiftUI
import UniformTypeIdentifiers

struct ConverterView: View {
    @StateObject private var model = ConverterModel()
    @ObservedObject private var updater = Updater.shared
    @State private var isDropTargeted = false
    @State private var showingImporter = false

    var body: some View {
        VStack(spacing: 0) {
            if model.items.isEmpty {
                emptyState
            } else {
                fileList
            }
            Divider()
            controls
        }
        .dropDestination(for: URL.self) { urls, _ in
            model.add(urls: urls)
            return true
        } isTargeted: { isDropTargeted = $0 }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 3, dash: [8]))
                    .padding(8)
                    .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                    .allowsHitTesting(false)
            }
        }
        .task { await updater.autoCheck() }
        .alert(updateAlertTitle, isPresented: $updater.showResult) {
            if updater.state == .available {
                Button("Install & Relaunch") {
                    Task { await updater.installLatest() }
                }
                Button("Later", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: {
            Text(updateAlertMessage)
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.image, .folder],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                model.add(urls: urls)
            }
        }
    }

    private var updateAlertTitle: String {
        switch updater.state {
        case .available: return "Update Available"
        case .upToDate: return "You're Up to Date"
        case .failed: return "Update Check Failed"
        default: return "Software Update"
        }
    }

    private var updateAlertMessage: String {
        switch updater.state {
        case .available:
            let notes = updater.latest?.notes.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let header = "WebP Converter \(updater.latest?.version ?? "") is available (you have \(updater.currentVersion))."
            return notes.isEmpty ? header : header + "\n\n" + notes.prefix(400)
        case .upToDate:
            return "WebP Converter \(updater.currentVersion) is the latest version."
        case .failed(let message):
            return message
        default:
            return ""
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 52))
                .foregroundStyle(.secondary)
            Text("Drop images or folders here")
                .font(.title3.weight(.medium))
            Text("PNG, JPEG, HEIC, TIFF, GIF, BMP and more → WebP")
                .font(.callout)
                .foregroundStyle(.secondary)
            Button("Choose Files…") { showingImporter = true }
                .keyboardShortcut("o", modifiers: .command)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var fileList: some View {
        List {
            ForEach(model.items) { item in
                HStack(spacing: 10) {
                    statusIcon(for: item)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.fileName)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        statusDetail(for: item)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if case .done(let outputURL, _, _) = item.status {
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([outputURL])
                        } label: {
                            Image(systemName: "magnifyingglass.circle")
                        }
                        .buttonStyle(.plain)
                        .help("Show in Finder")
                    }
                    Button {
                        model.remove(item)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .disabled(item.status == .converting)
                    .help("Remove from list")
                }
                .padding(.vertical, 2)
            }
        }
        .listStyle(.inset)
        .safeAreaInset(edge: .top) {
            HStack {
                Text("\(model.items.count) file(s)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Add…") { showingImporter = true }
                    .controlSize(.small)
                Button("Clear Finished") { model.clearFinished() }
                    .controlSize(.small)
                Button("Remove All") { model.removeAll() }
                    .controlSize(.small)
                    .disabled(model.isConverting)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.bar)
        }
    }

    @ViewBuilder
    private func statusIcon(for item: ConversionItem) -> some View {
        switch item.status {
        case .pending:
            Image(systemName: "circle.dashed").foregroundStyle(.secondary)
        case .converting:
            ProgressView().controlSize(.small)
        case .done:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
    }

    @ViewBuilder
    private func statusDetail(for item: ConversionItem) -> some View {
        switch item.status {
        case .pending:
            Text("Waiting")
        case .converting:
            Text("Converting…")
        case .done(let outputURL, let inBytes, let outBytes):
            let saved = inBytes > 0
                ? " (\(Int((1 - Double(outBytes) / Double(inBytes)) * 100))% smaller)"
                : ""
            Text("\(outputURL.lastPathComponent) — \(formatBytes(inBytes)) → \(formatBytes(outBytes))\(saved)")
        case .failed(let message):
            Text(message)
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Lossless", isOn: $model.lossless)
                        .toggleStyle(.checkbox)

                    HStack {
                        Text("Quality")
                        Slider(value: $model.quality, in: 1...100)
                            .frame(width: 180)
                            .disabled(model.lossless)
                        Text("\(Int(model.quality))")
                            .monospacedDigit()
                            .frame(width: 30, alignment: .trailing)
                            .foregroundStyle(model.lossless ? .secondary : .primary)
                    }
                }

                Spacer()

                destinationPicker
            }

            HStack {
                let summary = model.completedSummary
                if summary.count > 0 {
                    Text("Converted \(summary.count): \(formatBytes(summary.inBytes)) → \(formatBytes(summary.outBytes))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if model.isConverting {
                    Button("Cancel") { model.cancel() }
                }
                Button(model.isConverting ? "Converting…" : "Convert to WebP") {
                    model.convertAll()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(model.isConverting || model.pendingCount == 0)
            }
        }
        .padding(12)
    }

    private var destinationPicker: some View {
        Menu {
            Button("Same folder as original") { model.destination = .sameFolder }
            Button("Choose folder…") {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = true
                panel.canChooseFiles = false
                panel.canCreateDirectories = true
                panel.prompt = "Use This Folder"
                if panel.runModal() == .OK, let url = panel.url {
                    model.destination = .custom(url)
                }
            }
        } label: {
            switch model.destination {
            case .sameFolder:
                Label("Save: same folder", systemImage: "folder")
            case .custom(let url):
                Label("Save: \(url.lastPathComponent)", systemImage: "folder.fill")
            }
        }
        .fixedSize()
    }
}
