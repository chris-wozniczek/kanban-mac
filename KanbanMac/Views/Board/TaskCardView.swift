import SwiftData
import SwiftUI

struct TaskCardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let task: TaskItem
    let project: Project

    @State private var isHovered = false

    private var isSelected: Bool {
        appState.selectedTaskID == task.id
    }

    private var hasNotes: Bool {
        !task.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var notePreview: String? {
        let trimmed = task.notes
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "`", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var showLeftAccentStripe: Bool {
        task.column == .blocked || (task.priority == .high && task.column != .done)
    }

    var body: some View {
        HStack(spacing: 0) {
            if showLeftAccentStripe {
                Rectangle()
                    .fill(task.column == .blocked ? KanbanColumn.blocked.tintColor.opacity(0.75) : TaskPriority.high.tintColor.opacity(0.65))
                    .frame(width: 2.5)
            }

            VStack(alignment: .leading, spacing: 7) {
                // Trello-style top label chips row
                if !task.tags.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(task.tags.prefix(3), id: \.self) { tag in
                            TagChipView(tag: tag)
                        }
                        if task.tags.count > 3 {
                            Text("+\(task.tags.count - 3)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.tertiary)
                        }
                        Spacer(minLength: 0)
                    }
                }

                // Title + hover quick-edit button
                HStack(alignment: .top, spacing: 6) {
                    Text(task.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(task.column == .done ? Color.primary.opacity(0.68) : Color.primary)
                        .strikethrough(task.column == .done, color: Color.secondary.opacity(0.6))
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)

#if os(macOS)
                    if isHovered || isSelected {
                        Button {
                            appState.selectedTaskID = task.id
                            appState.editingTask = task
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 20, height: 20)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(Color.primary.opacity(0.065))
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Edit Task (⌘E)")
                    }
#endif
                }

                // Compact Markdown note preview
                if let notePreview {
                    Text(notePreview)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Jira-style metadata footer: issue key on left, due date & priority icon on right
                HStack(spacing: 5) {
                    HStack(spacing: 4) {
                        Image(systemName: task.column == .done ? "checkmark.square.fill" : "checkmark.square")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(task.column == .done ? KanbanColumn.done.tintColor : Color.secondary.opacity(0.75))

                        Text(task.issueKey)
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        if hasNotes {
                            Image(systemName: "text.alignleft")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.tertiary)
                                .padding(.leading, 1)
                        }
                    }

                    Spacer(minLength: 4)

                    if isHovered {
                        HStack(spacing: 2) {
                            if let prev = task.column.previous {
                                moveButton(systemImage: "chevron.left", destination: prev)
                            }
                            if let next = task.column.next {
                                moveButton(systemImage: "chevron.right", destination: next)
                            }
                        }
                        .transition(.opacity)
                    } else {
                        if let dueDate = task.dueDate {
                            DueDateBadgeView(date: dueDate, status: task.dueDateStatus())
                        }
                        PriorityPillView(priority: task.priority, compact: true, iconOnly: true)
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
        }
#if os(iOS)
        .frame(maxWidth: .infinity, alignment: .leading)
#endif
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isHovered ? Theme.cardHoverBackground : Theme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    isSelected ? Color.accentColor.opacity(0.85) : Theme.hairlineBorder,
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
        .shadow(color: Theme.cardShadow, radius: isHovered ? 6 : 2.5, y: isHovered ? 3 : 1)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
#if os(iOS)
        .onTapGesture {
            appState.selectedTaskID = task.id
            appState.editingTask = task
        }
        .accessibilityAddTraits(.isButton)
#else
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isHovered = hovering
            }
        }
        .onTapGesture(count: 2) {
            appState.selectedTaskID = task.id
            appState.editingTask = task
        }
        .onTapGesture(count: 1) {
            withAnimation(Theme.snappyAnimation) {
                appState.selectedTaskID = task.id
            }
        }
#endif
        .contextMenu {
            Button {
                appState.selectedTaskID = task.id
                appState.editingTask = task
            } label: {
                Label("Edit Task…", systemImage: "pencil")
            }

            Menu("Move to") {
                ForEach(KanbanColumn.allCases) { destination in
                    Button {
                        move(to: destination)
                    } label: {
                        Label(destination.title, systemImage: destination.systemImage)
                    }
                    .disabled(destination == task.column)
                }
            }

            Menu("Priority") {
                ForEach(TaskPriority.allCases.reversed()) { priority in
                    Button {
                        task.priority = priority
                        task.updatedAt = Date()
                        try? modelContext.save()
                    } label: {
                        Label(priority.title, systemImage: priority.symbolName)
                    }
                }
            }

            Divider()

            Button {
                withAnimation(Theme.springAnimation) {
                    task.isArchived = true
                    task.updatedAt = Date()
                    if appState.selectedTaskID == task.id {
                        appState.selectedTaskID = nil
                    }
                    try? modelContext.save()
                }
                appState.showToast("Archived \(task.issueKey)")
            } label: {
                Label("Archive Task", systemImage: "archivebox")
            }

            Button(role: .destructive) {
                withAnimation(Theme.springAnimation) {
                    if appState.selectedTaskID == task.id {
                        appState.selectedTaskID = nil
                    }
                    BoardService.deleteTask(task, context: modelContext)
                    try? modelContext.save()
                }
                appState.showToast("Deleted task")
            } label: {
                Label("Delete Task", systemImage: "trash")
            }
        }
    }

    private func moveButton(systemImage: String, destination: KanbanColumn) -> some View {
        Button {
            move(to: destination)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 18)
                .background(
                    RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
        }
        .buttonStyle(.plain)
        .help("Move to \(destination.title)")
    }

    private func move(to destination: KanbanColumn) {
        withAnimation(Theme.springAnimation) {
            BoardService.moveTask(task, to: destination, in: project)
            try? modelContext.save()
        }
    }
}

struct TaskCardDragPreview: View {
    let task: TaskItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(task.issueKey)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(task.title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(2)
            PriorityPillView(priority: task.priority, compact: true)
        }
        .padding(11)
        .frame(width: 230, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Theme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.75), lineWidth: 1.5)
        )
    }
}
