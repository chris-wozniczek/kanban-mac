import SwiftData
import SwiftUI

struct ArchiveSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let project: Project

    private var archived: [TaskItem] {
        project.archivedTasks
    }

#if os(iOS)
    var body: some View {
        NavigationStack {
            Group {
                if archived.isEmpty {
                    ContentUnavailableView(
                        "No Archived Tasks",
                        systemImage: "archivebox",
                        description: Text("Archive a task from its card, or archive all completed tasks from Done.")
                    )
                } else {
                    List(archived) { task in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(task.title).font(.headline)
                                PriorityPillView(priority: task.priority, compact: true)
                            }
                            Spacer()
                            Button("Restore") { restore(task) }
                                .buttonStyle(.bordered)
                        }
                        .swipeActions(allowsFullSwipe: false) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                delete(task)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Archive")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !archived.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Clear All", role: .destructive, action: clearAllArchived)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
#else
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "archivebox.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(project.accentColor)
                    Text("Archived Tasks — \(project.name)")
                        .font(.system(size: 14, weight: .semibold))
                }
                Spacer()
                if !archived.isEmpty {
                    Button("Clear All", role: .destructive) {
                        clearAllArchived()
                    }
                    .buttonStyle(PillButtonStyle())
                }
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider().opacity(0.5)

            if archived.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "archivebox")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("No Archived Tasks")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Use the Archive button on the Done column (⇧⌘A) to keep your board clean.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 320)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(archived) { task in
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .lineLimit(1)
                                    HStack(spacing: 6) {
                                        PriorityPillView(priority: task.priority, compact: true)
                                        if let completed = task.completedAt {
                                            Text("Completed \(completed.formatted(date: .abbreviated, time: .omitted))")
                                                .font(.system(size: 11))
                                                .foregroundStyle(.secondary)
                                        }
                                        ForEach(task.tags.prefix(3), id: \.self) { tag in
                                            TagChipView(tag: tag)
                                        }
                                    }
                                }

                                Spacer()

                                Button("Restore") {
                                    restore(task)
                                }
                                .buttonStyle(PillButtonStyle())

                                Button(role: .destructive) {
                                    delete(task)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(red: 0.94, green: 0.34, blue: 0.34))
                                }
                                .buttonStyle(PillButtonStyle())
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Theme.cardBackground)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                            )
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(width: 520, height: 420)
    }
#endif

    private func restore(_ task: TaskItem) {
        withAnimation(Theme.springAnimation) {
            BoardService.restoreTask(task, to: .done, in: project)
            try? modelContext.save()
        }
        appState.showToast("Restored \"\(task.title)\"")
    }

    private func delete(_ task: TaskItem) {
        withAnimation(Theme.springAnimation) {
            BoardService.deleteTask(task, context: modelContext)
            try? modelContext.save()
        }
    }

    private func clearAllArchived() {
        for task in archived {
            BoardService.deleteTask(task, context: modelContext)
        }
        try? modelContext.save()
        appState.showToast("Cleared archive")
    }
}
