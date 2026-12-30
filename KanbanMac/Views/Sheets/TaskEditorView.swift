import SwiftData
import SwiftUI

struct TaskEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    let task: TaskItem
    let project: Project

    @State private var title: String
    @State private var notes: String
    @State private var column: KanbanColumn
    @State private var priority: TaskPriority
    @State private var tags: [String]
    @State private var newTagInput: String = ""
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var isPreviewingMarkdown: Bool = false

    init(task: TaskItem, project: Project) {
        self.task = task
        self.project = project
        self._title = State(initialValue: task.title)
        self._notes = State(initialValue: task.notes)
        self._column = State(initialValue: task.column)
        self._priority = State(initialValue: task.priority)
        self._tags = State(initialValue: task.tags)
        self._hasDueDate = State(initialValue: task.dueDate != nil)
        self._dueDate = State(initialValue: task.dueDate ?? Date())
    }

#if os(iOS)
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Title").font(.headline)
                        TextField("Task title", text: $title, axis: .vertical)
                            .font(.title3.weight(.semibold))
                            .padding(12)
                            .background(editorBackground)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description (Markdown)").font(.headline)
                        Picker("Markdown mode", selection: $isPreviewingMarkdown) {
                            Text("Write").tag(false)
                            Text("Preview").tag(true)
                        }
                        .pickerStyle(.segmented)

                        if isPreviewingMarkdown {
                            MarkdownPreviewView(markdown: notes)
                                .padding(12)
                                .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
                                .background(editorBackground)
                        } else {
                            TextEditor(text: $notes)
                                .font(.body.monospaced())
                                .accessibilityLabel("Markdown description")
                                .scrollContentBackground(.hidden)
                                .padding(8)
                                .frame(minHeight: 160)
                                .background(editorBackground)
                        }
                    }

                    mobileDetails
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(task.issueKey)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    Menu {
                        Button("Archive Task", systemImage: "archivebox", action: archiveTask)
                        Button("Delete Task", systemImage: "trash", role: .destructive, action: deleteTask)
                    } label: {
                        Label("Task Actions", systemImage: "ellipsis")
                    }
                    Button("Save", action: saveAndDismiss)
                }
            }
        }
    }

    private var mobileDetails: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Details").font(.headline)
            LabeledContent("Status") {
                Picker("Status", selection: $column) {
                    ForEach(KanbanColumn.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .labelsHidden()
                .accessibilityLabel("Status")
            }
            LabeledContent("Priority") {
                Picker("Priority", selection: $priority) {
                    ForEach(TaskPriority.allCases) { option in
                        Label(option.title, systemImage: option.symbolName).tag(option)
                    }
                }
                .labelsHidden()
                .accessibilityLabel("Priority")
            }
            Toggle("Due Date", isOn: $hasDueDate)
            if hasDueDate {
                DatePicker("Date", selection: $dueDate, displayedComponents: .date)
            }
            Text("Labels").font(.subheadline.weight(.semibold))
            if !tags.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92))], alignment: .leading) {
                    ForEach(tags, id: \.self) { tag in
                        TagChipView(tag: tag, removable: true) {
                            tags.removeAll { $0 == tag }
                        }
                    }
                }
            }
            HStack {
                TextField("Add label", text: $newTagInput)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.done)
                    .onSubmit(addTagFromInput)
                Button("Add", action: addTagFromInput)
                    .disabled(newTagInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            Text("Created \(task.createdAt.formatted(date: .abbreviated, time: .omitted))")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Updated \(task.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
#else
    var body: some View {
        VStack(spacing: 0) {
            // Top breadcrumb bar (Jira style)
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: project.iconName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text(project.name)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("/")
                        .foregroundStyle(.quaternary)
                    Text(task.issueKey)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.primary)
                }

                Spacer()

                Button {
                    archiveTask()
                } label: {
                    Label("Archive", systemImage: "archivebox")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .buttonStyle(PillButtonStyle())

                Button(role: .destructive) {
                    deleteTask()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color(red: 0.78, green: 0.36, blue: 0.36))
                }
                .buttonStyle(PillButtonStyle())
                .help("Delete Task")

                Button {
                    saveAndDismiss()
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
            .padding(.vertical, 13)

            Divider().opacity(0.5)

            // Jira-style two-column issue layout: Main content (left) + Details panel (right)
            HStack(spacing: 0) {
                // Left pane: Title + Markdown Description
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        TextField("Task title", text: $title, axis: .vertical)
                            .textFieldStyle(.plain)
                            .font(.system(size: 20, weight: .bold))
                            .lineLimit(1...3)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                sectionLabel("DESCRIPTION (MARKDOWN)")
                                Spacer()
                                HStack(spacing: 2) {
                                    modeToggleButton("Write", selected: !isPreviewingMarkdown) {
                                        isPreviewingMarkdown = false
                                    }
                                    modeToggleButton("Preview", selected: isPreviewingMarkdown) {
                                        isPreviewingMarkdown = true
                                    }
                                }
                                .padding(2)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(Theme.controlBackground)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                                )
                            }

                            if isPreviewingMarkdown {
                                MarkdownPreviewView(markdown: notes)
                                    .padding(14)
                                    .frame(minHeight: 260, alignment: .topLeading)
                                    .background(editorBackground)
                            } else {
                                TextEditor(text: $notes)
                                    .font(.system(size: 13, design: .monospaced))
                                    .scrollContentBackground(.hidden)
                                    .padding(10)
                                    .frame(minHeight: 260)
                                    .background(editorBackground)
                            }
                        }
                    }
                    .padding(22)
                }
                .frame(maxWidth: .infinity)

                Divider().opacity(0.5)

                // Right pane: Structured Jira Details Sidebar
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        sectionLabel("DETAILS")

                        // Status selector
                        VStack(alignment: .leading, spacing: 6) {
                            detailFieldLabel("Status")
                            VStack(spacing: 4) {
                                ForEach(KanbanColumn.allCases) { col in
                                    Button {
                                        column = col
                                    } label: {
                                        HStack(spacing: 7) {
                                            Circle()
                                                .fill(col.tintColor)
                                                .frame(width: 7, height: 7)
                                            Text(col.title)
                                                .font(.system(size: 12, weight: column == col ? .semibold : .medium))
                                            Spacer()
                                            if column == col {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(column == col ? Color.primary.opacity(0.085) : Theme.controlBackground)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(column == col ? Color.primary.opacity(0.18) : Theme.hairlineBorder, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Priority selector
                        VStack(alignment: .leading, spacing: 6) {
                            detailFieldLabel("Priority")
                            HStack(spacing: 4) {
                                ForEach(TaskPriority.allCases) { level in
                                    Button {
                                        priority = level
                                    } label: {
                                        HStack(spacing: 3) {
                                            Image(systemName: level.symbolName)
                                                .font(.system(size: 8.5, weight: .bold))
                                                .foregroundStyle(level.tintColor)
                                            Text(level.title)
                                                .font(.system(size: 11, weight: priority == level ? .semibold : .medium))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(priority == level ? Color.primary.opacity(0.09) : Theme.controlBackground)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(priority == level ? Color.primary.opacity(0.20) : Theme.hairlineBorder, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Due date
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                detailFieldLabel("Due Date")
                                Spacer()
                                Toggle("", isOn: $hasDueDate)
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                    .controlSize(.mini)
                            }
                            if hasDueDate {
                                DatePicker("", selection: $dueDate, displayedComponents: .date)
                                    .labelsHidden()
                                    .datePickerStyle(.compact)
                            } else {
                                Text("None")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        // Labels / Tags
                        VStack(alignment: .leading, spacing: 7) {
                            detailFieldLabel("Labels")
                            if !tags.isEmpty {
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 5)], alignment: .leading, spacing: 5) {
                                    ForEach(tags, id: \.self) { tag in
                                        TagChipView(tag: tag, removable: true) {
                                            withAnimation(Theme.snappyAnimation) {
                                                tags.removeAll { $0 == tag }
                                            }
                                        }
                                    }
                                }
                            }
                            TextField("Add label + Return…", text: $newTagInput)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11.5))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(Theme.controlBackground)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                                )
                                .onSubmit {
                                    addTagFromInput()
                                }
                        }

                        Divider().opacity(0.45)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Created \(task.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.tertiary)
                            Text("Updated \(task.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 20)
                }
                .frame(width: 235)
                .background(Theme.columnBackground.opacity(0.55))
            }

            Divider().opacity(0.5)

            // Footer
            HStack {
                Text("⌘↩ to save changes")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button("Save Changes") {
                    saveAndDismiss()
                }
                .buttonStyle(PillButtonStyle(prominent: true, tint: project.accentColor))
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 720, height: 550)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .bold))
            .tracking(0.7)
            .foregroundStyle(.secondary)
    }

    private func detailFieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(.secondary)
    }

    private func modeToggleButton(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color.primary : Color.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(selected ? Color.primary.opacity(0.10) : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }
#endif

    private var editorBackground: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(Theme.controlBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
            )
    }

    private func addTagFromInput() {
        let parsed = BoardService.parseTagString(newTagInput)
        guard !parsed.isEmpty else { return }
        tags = BoardService.normalizeTags(tags + parsed)
        newTagInput = ""
    }

    private func saveAndDismiss() {
        if !newTagInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            addTagFromInput()
        }
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.title = cleanedTitle.isEmpty ? "Untitled Task" : cleanedTitle
        task.notes = notes
        task.priority = priority
        task.tags = BoardService.normalizeTags(tags)
        task.dueDate = hasDueDate ? dueDate : nil
        task.updatedAt = Date()

        if task.column != column {
            BoardService.moveTask(task, to: column, in: project)
        }

        try? modelContext.save()
        dismiss()
    }

    private func archiveTask() {
        task.isArchived = true
        task.updatedAt = Date()
        if appState.selectedTaskID == task.id {
            appState.selectedTaskID = nil
        }
        try? modelContext.save()
        appState.showToast("Archived \(task.issueKey)")
        dismiss()
    }

    private func deleteTask() {
        if appState.selectedTaskID == task.id {
            appState.selectedTaskID = nil
        }
        BoardService.deleteTask(task, context: modelContext)
        try? modelContext.save()
        appState.showToast("Deleted task")
        dismiss()
    }
}
