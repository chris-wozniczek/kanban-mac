import SwiftData
import SwiftUI

@main
struct KanbanMacApp: App {
    let modelContainer: ModelContainer
    @State private var appState = AppState()

    init() {
        let schema = Schema([Project.self, TaskItem.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
        SampleDataSeeder.seedIfNeeded(context: modelContainer.mainContext)
    }

    var body: some Scene {
#if os(macOS)
        Window("Kanban", id: "main") {
            MainWindowView()
                .environment(appState)
                .modelContainer(modelContainer)
                .frame(minWidth: 960, minHeight: 620)
        }
        .defaultSize(width: 1240, height: 780)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            KanbanCommands(appState: appState, modelContext: modelContainer.mainContext)
        }

        MenuBarExtra("Kanban Quick Capture", systemImage: "rectangle.3.group.fill") {
            MenuBarQuickCaptureView()
                .environment(appState)
                .modelContainer(modelContainer)
        }
        .menuBarExtraStyle(.window)
#else
        WindowGroup {
            MainWindowView()
                .environment(appState)
                .modelContainer(modelContainer)
        }
#endif
    }
}

#if os(macOS)
struct KanbanCommands: Commands {
    let appState: AppState
    let modelContext: ModelContext

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Task") {
                appState.openQuickAdd(column: .backlog)
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("New Project") {
                appState.isNewProjectPresented = true
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
        }

        CommandMenu("Board") {
            Button("Search & Filter") {
                appState.requestSearchFocus()
            }
            .keyboardShortcut("f", modifiers: .command)

            Divider()

            Button("Edit Selected Task") {
                editSelectedTask()
            }
            .keyboardShortcut("e", modifiers: .command)

            Button("Move Task Left") {
                moveSelectedTask(direction: -1)
            }
            .keyboardShortcut(.leftArrow, modifiers: [.command, .shift])

            Button("Move Task Right") {
                moveSelectedTask(direction: 1)
            }
            .keyboardShortcut(.rightArrow, modifiers: [.command, .shift])

            Divider()

            ForEach(KanbanColumn.allCases) { column in
                Button("Move Task to \(column.title)") {
                    moveSelectedTask(to: column)
                }
                .keyboardShortcut(KeyEquivalent(Character(column.shortcutDigit)), modifiers: .command)
            }

            Divider()

            Button("Archive Completed Tasks") {
                archiveDone()
            }
            .keyboardShortcut("a", modifiers: [.command, .shift])

            Menu("Export") {
                Button("Export Current Project as JSON…") {
                    if let project = currentProject() {
                        appState.exportProjectAsJSON(project)
                    }
                }
                Button("Export Current Project as Markdown…") {
                    if let project = currentProject() {
                        appState.exportProjectAsMarkdown(project)
                    }
                }
                Divider()
                Button("Export All Projects as JSON…") {
                    appState.exportAllAsJSON(fetchProjects())
                }
            }
        }
    }

    @MainActor
    private func fetchProjects() -> [Project] {
        let descriptor = FetchDescriptor<Project>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    @MainActor
    private func currentProject() -> Project? {
        appState.selectedProject(from: fetchProjects())
    }

    @MainActor
    private func editSelectedTask() {
        guard let project = currentProject(), let task = appState.selectedTask(in: project) else { return }
        appState.editingTask = task
    }

    @MainActor
    private func moveSelectedTask(direction: Int) {
        guard let project = currentProject(), let task = appState.selectedTask(in: project) else { return }
        let target: KanbanColumn? = direction < 0 ? task.column.previous : task.column.next
        guard let destination = target else { return }
        withAnimation(Theme.springAnimation) {
            BoardService.moveTask(task, to: destination, in: project)
            try? modelContext.save()
        }
        appState.showToast("Moved to \(destination.title)")
    }

    @MainActor
    private func moveSelectedTask(to destination: KanbanColumn) {
        guard let project = currentProject(), let task = appState.selectedTask(in: project) else { return }
        guard task.column != destination else { return }
        withAnimation(Theme.springAnimation) {
            BoardService.moveTask(task, to: destination, in: project)
            try? modelContext.save()
        }
        appState.showToast("Moved to \(destination.title)")
    }

    @MainActor
    private func archiveDone() {
        guard let project = currentProject() else { return }
        let count = withAnimation(Theme.springAnimation) {
            let archived = BoardService.archiveDoneTasks(in: project)
            try? modelContext.save()
            return archived
        }
        if count > 0 {
            appState.showToast("Archived \(count) completed \(count == 1 ? "task" : "tasks")")
        } else {
            appState.showToast("No completed tasks to archive")
        }
    }
}
#endif
