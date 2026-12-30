#if os(macOS)
import AppKit
#endif
import Foundation
import Observation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

@Observable
@MainActor
public final class AppState {
    public var selectedProjectID: UUID?
    public var selectedTaskID: UUID?
    public var editingTask: TaskItem?
    public var isQuickAddPresented: Bool = false
    public var quickAddDefaultColumn: KanbanColumn = .backlog
    public var isArchivePresented: Bool = false
    public var isNewProjectPresented: Bool = false
    public var editingProject: Project?
    public var filter: TaskFilter = TaskFilter()
    public var searchFocusTrigger: Int = 0
    public var draggingTaskID: UUID?
    public var toastMessage: String?
#if os(iOS)
    var pendingExport: ExportRequest?
    var isExportPresented = false
#endif

    private var toastDismissTask: Task<Void, Never>?

    public init() {}

    public func showToast(_ message: String) {
        toastDismissTask?.cancel()
        withAnimation(Theme.snappyAnimation) {
            toastMessage = message
        }
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation(Theme.snappyAnimation) {
                self?.toastMessage = nil
            }
        }
    }

    public func requestSearchFocus() {
        searchFocusTrigger += 1
    }

    public func openQuickAdd(column: KanbanColumn = .backlog) {
        quickAddDefaultColumn = column
        isQuickAddPresented = true
    }

    public func selectedProject(from projects: [Project]) -> Project? {
        if let id = selectedProjectID, let match = projects.first(where: { $0.id == id }) {
            return match
        }
        return projects.first
    }

    public func selectedTask(in project: Project?) -> TaskItem? {
        guard let project, let id = selectedTaskID else { return nil }
        return project.tasks.first { $0.id == id && !$0.isArchived }
    }

    public func exportProjectAsJSON(_ project: Project) {
        do {
            let data = try ExportService.exportJSON(projects: [project])
            presentExport(
                defaultName: "\(sanitizedFilename(project.name)).json",
                contentType: .json,
                data: data,
                successMessage: "Exported \(project.name) as JSON"
            )
        } catch {
            showToast("JSON export failed: \(error.localizedDescription)")
        }
    }

    public func exportAllAsJSON(_ projects: [Project]) {
        do {
            let data = try ExportService.exportJSON(projects: projects)
            presentExport(
                defaultName: "kanban-export.json",
                contentType: .json,
                data: data,
                successMessage: "Exported all projects as JSON"
            )
        } catch {
            showToast("JSON export failed: \(error.localizedDescription)")
        }
    }

    public func exportProjectAsMarkdown(_ project: Project) {
        let markdown = ExportService.exportMarkdown(project: project, includeArchived: true)
        guard let data = markdown.data(using: .utf8) else { return }
        presentExport(
            defaultName: "\(sanitizedFilename(project.name)).md",
            contentType: UTType(filenameExtension: "md") ?? .plainText,
            data: data,
            successMessage: "Exported \(project.name) as Markdown"
        )
    }

    private func presentExport(
        defaultName: String,
        contentType: UTType,
        data: Data,
        successMessage: String
    ) {
#if os(macOS)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [contentType]
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                showToast(successMessage)
            } catch {
                showToast("Could not save file: \(error.localizedDescription)")
            }
        }
#else
        pendingExport = ExportRequest(
            document: ExportDocument(data: data),
            filename: defaultName,
            contentType: contentType,
            successMessage: successMessage
        )
        isExportPresented = true
#endif
    }

#if os(iOS)
    func finishExport(_ result: Result<URL, Error>) {
        defer { pendingExport = nil }
        switch result {
        case .success:
            if let message = pendingExport?.successMessage {
                showToast(message)
            }
        case .failure(let error):
            showToast("Could not save file: \(error.localizedDescription)")
        }
    }
#endif

    private func sanitizedFilename(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_ "))
        let filtered = name.unicodeScalars.filter { allowed.contains($0) }
        let collapsed = String(String.UnicodeScalarView(filtered))
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "-")
            .lowercased()
        return collapsed.isEmpty ? "project" : collapsed
    }
}

#if os(iOS)
struct ExportRequest {
    let document: ExportDocument
    let filename: String
    let contentType: UTType
    let successMessage: String
}

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] {
        [.json, UTType(filenameExtension: "md") ?? .plainText]
    }
    let data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
#endif
