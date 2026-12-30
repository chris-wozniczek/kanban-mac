#if os(macOS)
import AppKit
import SwiftData
import SwiftUI

struct MenuBarQuickCaptureView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openWindow) private var openWindow
    @Environment(AppState.self) private var appState
    @Query(sort: [SortDescriptor(\Project.sortOrder), SortDescriptor(\Project.createdAt)])
    private var projects: [Project]

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var priority: TaskPriority = .medium
    @State private var tagsText: String = ""
    @State private var selectedDueOption: QuickDueOption = .none
    @State private var targetProjectID: UUID?
    @State private var justAddedMessage: String?
    @FocusState private var isTitleFocused: Bool

    enum QuickDueOption: String, CaseIterable, Identifiable {
        case none = "No date"
        case today = "Today"
        case tomorrow = "Tomorrow"
        case threeDays = "+3d"

        var id: String { rawValue }

        func resolvedDate(from now: Date = Date()) -> Date? {
            let calendar = Calendar.current
            switch self {
            case .none: return nil
            case .today: return now
            case .tomorrow: return calendar.date(byAdding: .day, value: 1, to: now)
            case .threeDays: return calendar.date(byAdding: .day, value: 3, to: now)
            }
        }
    }

    private var targetProject: Project? {
        if let id = targetProjectID, let match = projects.first(where: { $0.id == id }) {
            return match
        }
        return appState.selectedProject(from: projects)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "rectangle.3.group.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(targetProject?.accentColor ?? Color.accentColor)
                    Text("Quick Capture")
                        .font(.system(size: 13, weight: .semibold))
                }

                Spacer()

                Button {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                } label: {
                    HStack(spacing: 4) {
                        Text("Open Board")
                        Image(systemName: "arrow.up.forward.square")
                            .font(.system(size: 10.5))
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if let project = targetProject {
                // Project picker
                HStack(spacing: 6) {
                    Text("Into")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)

                    Menu {
                        ForEach(projects) { proj in
                            Button {
                                targetProjectID = proj.id
                            } label: {
                                Label(proj.name, systemImage: proj.iconName)
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(project.accentColor)
                                .frame(width: 7, height: 7)
                            Text(project.name)
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                        )
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()

                    Text("→ Backlog")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.tertiary)

                    Spacer()
                }

                // Title input
                TextField("Capture a task…", text: $title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5, weight: .medium))
                    .focused($isTitleFocused)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.controlBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(
                                isTitleFocused ? project.accentColor.opacity(0.75) : Theme.hairlineBorder,
                                lineWidth: 1.2
                            )
                    )
                    .onSubmit {
                        capture(into: project)
                    }

                // Optional short note
                TextField("Optional note (Markdown)…", text: $notes)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6.5)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.controlBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                    )

                // Priority & tags row
                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        ForEach(TaskPriority.allCases) { level in
                            Button {
                                priority = level
                            } label: {
                                Text(level.title)
                                    .font(.system(size: 10.5, weight: priority == level ? .semibold : .medium))
                                    .foregroundStyle(priority == level ? level.tintColor : .secondary)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(priority == level ? level.tintColor.opacity(0.15) : Color.primary.opacity(0.05))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    TextField("#tags", text: $tagsText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Theme.controlBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                        )
                }

                // Quick due date pills + submit button
                HStack(spacing: 4) {
                    ForEach(QuickDueOption.allCases) { option in
                        Button {
                            selectedDueOption = option
                        } label: {
                            Text(option.rawValue)
                                .font(.system(size: 10.5, weight: selectedDueOption == option ? .semibold : .medium))
                                .foregroundStyle(selectedDueOption == option ? Color.primary : Color.secondary)
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                                        .fill(selectedDueOption == option ? Color.primary.opacity(0.11) : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button("Add") {
                        capture(into: project)
                    }
                    .buttonStyle(PillButtonStyle(prominent: true, tint: project.accentColor))
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if let message = justAddedMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color(red: 0.22, green: 0.78, blue: 0.52))
                        Text(message)
                            .font(.system(size: 11.5, weight: .medium))
                            .lineLimit(1)
                    }
                    .transition(.opacity)
                }

                Divider().opacity(0.5)

                // Live column summary strip
                HStack(spacing: 0) {
                    ForEach(KanbanColumn.allCases) { column in
                        let count = BoardService.orderedTasks(in: project, column: column).count
                        VStack(spacing: 2) {
                            Text("\(count)")
                                .font(.system(size: 12.5, weight: .bold))
                                .monospacedDigit()
                            Text(column.title)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                Text("Create a project in the main window to start capturing tasks.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 340)
        .onAppear {
            if targetProjectID == nil {
                targetProjectID = appState.selectedProject(from: projects)?.id
            }
            isTitleFocused = true
        }
    }

    private func capture(into project: Project) {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        BoardService.createTask(
            in: project,
            title: cleaned,
            notes: notes,
            column: .backlog,
            priority: priority,
            tags: BoardService.parseTagString(tagsText),
            dueDate: selectedDueOption.resolvedDate(),
            context: modelContext
        )
        try? modelContext.save()

        withAnimation(Theme.snappyAnimation) {
            justAddedMessage = "Added \"\(cleaned)\" to Backlog"
        }
        title = ""
        notes = ""
        tagsText = ""
        selectedDueOption = .none
        isTitleFocused = true

        Task {
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation(Theme.snappyAnimation) {
                justAddedMessage = nil
            }
        }
    }
}
#endif
