import SwiftData
import SwiftUI

struct KanbanColumnView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let project: Project
    let column: KanbanColumn

    @State private var isInlineAdding = false
    @State private var isColumnDropTargeted = false
    @State private var dropTargetTaskID: UUID?

    private var tasks: [TaskItem] {
        BoardService.filteredTasks(in: project, column: column, filter: appState.filter)
    }

    private var totalColumnCount: Int {
        BoardService.orderedTasks(in: project, column: column).count
    }

#if os(iOS)
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if tasks.isEmpty {
                    emptyColumnPlaceholder
                }
                ForEach(tasks) { task in
                    TaskCardView(task: task, project: project)
                }
            }
            .padding(4)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 8) {
            if isInlineAdding {
                InlineTaskAddView(project: project, column: column) {
                    isInlineAdding = false
                }
                .padding(4)
            } else {
                HStack {
                    Button {
                        isInlineAdding = true
                    } label: {
                        Label("Add a card", systemImage: "plus")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if column == .done && totalColumnCount > 0 {
                        Button("Archive Done", systemImage: "archivebox") {
                            archiveDoneTasks()
                        }
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 44, minHeight: 44)
                    }
                }
                .padding(.horizontal, 12)
                .background(Theme.columnBackground, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }
#else
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Subtle Jira/Trello top status accent bar
            Rectangle()
                .fill(column.tintColor.opacity(0.65))
                .frame(height: 2.5)

            columnHeader
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 9)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 8) {
                    if tasks.isEmpty && !isInlineAdding {
                        emptyColumnPlaceholder
                    } else {
                        ForEach(tasks) { task in
                            VStack(spacing: 0) {
                                if dropTargetTaskID == task.id {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color.accentColor)
                                        .frame(height: 3)
                                        .padding(.horizontal, 4)
                                        .padding(.bottom, 6)
                                        .transition(.opacity)
                                }

                                TaskCardView(task: task, project: project)
                                    .opacity(appState.draggingTaskID == task.id ? 0.45 : 1.0)
                                    .draggable(task.id.uuidString) {
                                        TaskCardDragPreview(task: task)
                                    }
                                    .dropDestination(for: String.self) { items, _ in
                                        dropTargetTaskID = nil
                                        return handleDrop(items: items, before: task.id)
                                    } isTargeted: { targeted in
                                        withAnimation(.easeInOut(duration: 0.14)) {
                                            dropTargetTaskID = targeted ? task.id : (dropTargetTaskID == task.id ? nil : dropTargetTaskID)
                                        }
                                    }
                            }
                        }
                    }

                    if isInlineAdding {
                        InlineTaskAddView(
                            project: project,
                            column: column,
                            onDismiss: {
                                withAnimation(Theme.snappyAnimation) {
                                    isInlineAdding = false
                                }
                            }
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                    }
                }
                .padding(.horizontal, 9)
                .padding(.bottom, 10)
                .frame(maxWidth: .infinity, minHeight: 80, alignment: .top)
            }

            if !isInlineAdding {
                Button {
                    withAnimation(Theme.snappyAnimation) {
                        isInlineAdding = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Add a card")
                            .font(.system(size: 12, weight: .medium))
                        Spacer()
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isColumnDropTargeted ? Theme.columnDropHighlight : Theme.columnBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(
                    isColumnDropTargeted ? column.tintColor.opacity(0.65) : Theme.hairlineBorder,
                    lineWidth: isColumnDropTargeted ? 1.5 : 1
                )
        )
        .dropDestination(for: String.self) { items, _ in
            isColumnDropTargeted = false
            dropTargetTaskID = nil
            return handleDrop(items: items, before: nil)
        } isTargeted: { targeted in
            withAnimation(.easeInOut(duration: 0.16)) {
                isColumnDropTargeted = targeted
            }
        }
    }

    private var columnHeader: some View {
        HStack(spacing: 7) {
            Text(column.title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(0.65)
                .foregroundStyle(.secondary)

            Text(appState.filter.isActive && tasks.count != totalColumnCount ? "\(tasks.count)/\(totalColumnCount)" : "\(tasks.count)")
                .font(.system(size: 10.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 1.5)
                .background(
                    Capsule()
                        .fill(Color.primary.opacity(0.065))
                )

            Spacer()

            if column == .done && totalColumnCount > 0 {
                Button {
                    archiveDoneTasks()
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "archivebox")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text("Archive")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                }
                .buttonStyle(.plain)
                .help("Archive all completed tasks (⇧⌘A)")
            }

            Button {
                withAnimation(Theme.snappyAnimation) {
                    isInlineAdding = true
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Add task to \(column.title)")
        }
    }
#endif

    private var emptyColumnPlaceholder: some View {
        VStack(spacing: 6) {
            Image(systemName: column.systemImage)
                .font(.system(size: 18, weight: .light))
                .foregroundStyle(.quaternary)
#if os(iOS)
            let emptyMessage = "No tasks in \(column.title)"
#else
            let emptyMessage = "Drop a card here"
#endif
            Text(appState.filter.isActive ? "No matching tasks" : emptyMessage)
                .font(.system(size: 11.5))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Color.primary.opacity(0.08))
        )
    }

#if os(macOS)
    private func handleDrop(items: [String], before targetTaskID: UUID?) -> Bool {
        guard let rawID = items.first,
              let draggedID = UUID(uuidString: rawID),
              let draggedTask = project.tasks.first(where: { $0.id == draggedID && !$0.isArchived }) else {
            return false
        }
        if draggedTask.id == targetTaskID {
            return false
        }
        withAnimation(Theme.springAnimation) {
            BoardService.moveTask(draggedTask, to: column, before: targetTaskID, in: project)
            try? modelContext.save()
        }
        appState.draggingTaskID = nil
        return true
    }
#endif

    private func archiveDoneTasks() {
        let count = withAnimation(Theme.springAnimation) {
            let archived = BoardService.archiveDoneTasks(in: project)
            try? modelContext.save()
            return archived
        }
        if count > 0 {
            appState.showToast("Archived \(count) completed \(count == 1 ? "task" : "tasks")")
        }
    }
}
