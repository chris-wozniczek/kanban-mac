import SwiftData
import SwiftUI

struct MainWindowView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Query(sort: [SortDescriptor(\Project.sortOrder), SortDescriptor(\Project.createdAt)])
    private var projects: [Project]

    @State private var columnVisibility: NavigationSplitViewVisibility = .all
#if os(iOS)
    @State private var preferredCompactColumn: NavigationSplitViewColumn = .detail
#endif

    private var activeProject: Project? {
        appState.selectedProject(from: projects)
    }

    var body: some View {
        @Bindable var state = appState

        splitView
        .onAppear {
            if appState.selectedProjectID == nil, let first = projects.first {
                appState.selectedProjectID = first.id
            }
        }
        .onChange(of: projects.map(\.id)) { _, ids in
            if let current = appState.selectedProjectID, !ids.contains(current) {
                appState.selectedProjectID = ids.first
            } else if appState.selectedProjectID == nil {
                appState.selectedProjectID = ids.first
            }
        }
        .sheet(isPresented: $state.isQuickAddPresented) {
            if let project = activeProject {
                QuickAddSheetView(
                    project: project,
                    defaultColumn: appState.quickAddDefaultColumn
                )
            }
        }
        .sheet(item: $state.editingTask) { task in
            if let project = task.project ?? activeProject {
                TaskEditorView(task: task, project: project)
            }
        }
        .sheet(isPresented: $state.isArchivePresented) {
            if let project = activeProject {
                ArchiveSheetView(project: project)
            }
        }
        .sheet(isPresented: $state.isNewProjectPresented) {
            ProjectEditorSheet(existingProjects: projects, projectToEdit: nil)
        }
        .sheet(item: $state.editingProject) { project in
            ProjectEditorSheet(existingProjects: projects, projectToEdit: project)
        }
#if os(iOS)
        .fileExporter(
            isPresented: $state.isExportPresented,
            document: appState.pendingExport?.document,
            contentTypes: appState.pendingExport.map { [$0.contentType] } ?? [],
            defaultFilename: appState.pendingExport?.filename,
            onCompletion: appState.finishExport,
            onCancellation: { appState.pendingExport = nil }
        )
#endif
    }

    @ViewBuilder
    private var splitView: some View {
#if os(iOS)
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $preferredCompactColumn) {
            ProjectSidebarView(projects: projects) {
                preferredCompactColumn = .detail
            }
        } detail: {
            detail
        }
#else
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ProjectSidebarView(projects: projects)
                .navigationSplitViewColumnWidth(min: 220, ideal: 248, max: 300)
        } detail: {
            detail
        }
#endif
    }

    private var detail: some View {
        ZStack(alignment: .bottom) {
            Theme.boardBackground.ignoresSafeArea()

            if let project = activeProject {
                BoardView(project: project, allProjects: projects)
                    .id(project.id)
            } else {
                emptyWorkspaceView
            }

            if let toast = appState.toastMessage {
                toastBanner(toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 18)
                    .allowsHitTesting(false)
            }
        }
    }

    private var emptyWorkspaceView: some View {
        VStack(spacing: 14) {
            Image(systemName: "rectangle.3.group")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(.secondary)
            Text("No Projects Yet")
                .font(.system(size: 18, weight: .semibold))
            Text("Create a personal project board to start organizing tasks.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Button {
                appState.isNewProjectPresented = true
            } label: {
                Label("New Project", systemImage: "plus")
            }
            .buttonStyle(PillButtonStyle(prominent: true))
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func toastBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Color(red: 0.22, green: 0.78, blue: 0.52))
            Text(message)
                .font(.system(size: 12.5, weight: .medium))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 12, y: 5)
    }
}
