import SwiftData
import SwiftUI

struct ProjectSidebarView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let projects: [Project]
#if os(iOS)
    let onSelect: () -> Void
#endif

    @State private var projectPendingDelete: Project?
    @State private var hoveredProjectID: UUID?

    private var totalOpenTasks: Int {
        projects.reduce(0) { $0 + $1.openTaskCount }
    }

    var body: some View {
        VStack(spacing: 0) {
#if os(macOS)
            HStack {
                Text("PROJECTS")
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    appState.isNewProjectPresented = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                }
                .buttonStyle(.plain)
                .help("New Project (⇧⌘N)")
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 8)
#endif

            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(projects) { project in
                        sidebarRow(for: project)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
            }

            Spacer(minLength: 0)

            Divider()
                .opacity(0.5)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.accentColor.opacity(0.8))
                        .frame(width: 6, height: 6)
                    Text("\(totalOpenTasks) open \(totalOpenTasks == 1 ? "task" : "tasks")")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Spacer()
                }

#if os(macOS)
                HStack(spacing: 8) {
                    shortcutHint("⌘N", "Add")
                    shortcutHint("⌘F", "Filter")
                    shortcutHint("⌘1-4", "Move")
                }
#endif
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
#if os(iOS)
        .navigationTitle("Projects")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Project", systemImage: "plus") {
                    appState.isNewProjectPresented = true
                }
            }
        }
#endif
        .alert(
            "Delete \"\(projectPendingDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { projectPendingDelete != nil },
                set: { if !$0 { projectPendingDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                projectPendingDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let project = projectPendingDelete {
                    deleteProject(project)
                }
                projectPendingDelete = nil
            }
        } message: {
            Text("This will permanently remove the project and all of its tasks.")
        }
    }

    private func sidebarRow(for project: Project) -> some View {
        let isSelected = appState.selectedProject(from: projects)?.id == project.id
        let isHovered = hoveredProjectID == project.id

        return Button {
            withAnimation(Theme.snappyAnimation) {
                appState.selectedProjectID = project.id
                appState.selectedTaskID = nil
                appState.filter.clear()
            }
#if os(iOS)
            onSelect()
#endif
        } label: {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(project.accentColor.opacity(isSelected ? 0.22 : 0.14))
                        .frame(width: 24, height: 24)
                    Image(systemName: project.iconName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(project.accentColor)
                }

                Text(project.name)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.85))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 4)

                Text("\(project.openTaskCount)")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? project.accentColor : Color.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(isSelected ? project.accentColor.opacity(0.14) : Color.primary.opacity(0.05))
                    )
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
#if os(iOS)
            .frame(minHeight: 48)
#endif
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        isSelected
                            ? Color.primary.opacity(0.09)
                            : (isHovered ? Color.primary.opacity(0.045) : Color.clear)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
#if os(macOS)
        .onHover { hovering in
            hoveredProjectID = hovering ? project.id : (hoveredProjectID == project.id ? nil : hoveredProjectID)
        }
#endif
        .contextMenu {
            Button {
                appState.editingProject = project
            } label: {
                Label("Rename & Customize…", systemImage: "pencil")
            }

            Divider()

            Button {
                appState.exportProjectAsJSON(project)
            } label: {
                Label("Export as JSON…", systemImage: "curlybraces")
            }

            Button {
                appState.exportProjectAsMarkdown(project)
            } label: {
                Label("Export as Markdown…", systemImage: "doc.text")
            }

            Divider()

            Button(role: .destructive) {
                projectPendingDelete = project
            } label: {
                Label("Delete Project", systemImage: "trash")
            }
        }
    }

    private func shortcutHint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 3) {
            Text(key)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 1.5)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
    }

    private func deleteProject(_ project: Project) {
        let deletedID = project.id
        modelContext.delete(project)
        try? modelContext.save()
        if appState.selectedProjectID == deletedID {
            appState.selectedProjectID = projects.first(where: { $0.id != deletedID })?.id
            appState.selectedTaskID = nil
        }
        appState.showToast("Deleted project")
    }
}
