import SwiftData
import SwiftUI

struct InlineTaskAddView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let project: Project
    let column: KanbanColumn
    let onDismiss: () -> Void

    @State private var title: String = ""
    @State private var priority: TaskPriority = .medium
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Task title…", text: $title)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .focused($isFocused)
                .onSubmit {
                    submitTask()
                }
#if os(macOS)
                .onExitCommand {
                    onDismiss()
                }
#endif

            HStack(spacing: 6) {
#if os(iOS)
                Picker("Priority", selection: $priority) {
                    ForEach(TaskPriority.allCases) { level in
                        Label(level.title, systemImage: level.symbolName).tag(level)
                    }
                }
                .labelsHidden()
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel("Priority")
#else
                HStack(spacing: 3) {
                    ForEach(TaskPriority.allCases) { level in
                        Button {
                            priority = level
                        } label: {
                            Circle()
                                .fill(level.tintColor.opacity(priority == level ? 1.0 : 0.25))
                                .frame(width: 9, height: 9)
                                .padding(3)
                                .background(
                                    Circle()
                                        .strokeBorder(priority == level ? level.tintColor : Color.clear, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Priority: \(level.title)")
                    }
                }
#endif

                Spacer()

#if os(iOS)
                Button("Cancel", action: onDismiss)
                Button("Add", action: submitTask)
                    .buttonStyle(.borderedProminent)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
#else
                Button("Cancel", action: onDismiss)
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.secondary)

                Button("Add") {
                    submitTask()
                }
                .buttonStyle(PillButtonStyle(prominent: true, tint: project.accentColor))
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
#endif
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.65), lineWidth: 1.5)
        )
        .onAppear {
            isFocused = true
        }
    }

    private func submitTask() {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        withAnimation(Theme.springAnimation) {
            let created = BoardService.createTask(
                in: project,
                title: cleaned,
                column: column,
                priority: priority,
                context: modelContext
            )
            try? modelContext.save()
            appState.selectedTaskID = created.id
        }
        title = ""
        isFocused = true
    }
}
