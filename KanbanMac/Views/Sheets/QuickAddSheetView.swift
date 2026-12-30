import SwiftData
import SwiftUI

struct QuickAddSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    let project: Project
    let defaultColumn: KanbanColumn

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var column: KanbanColumn
    @State private var priority: TaskPriority = .medium
    @State private var tagsText: String = ""
    @State private var hasDueDate: Bool = false
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 2, to: Date()) ?? Date()
    @FocusState private var isTitleFocused: Bool

    init(project: Project, defaultColumn: KanbanColumn = .backlog) {
        self.project = project
        self.defaultColumn = defaultColumn
        self._column = State(initialValue: defaultColumn)
    }

    private var parsedTags: [String] {
        BoardService.parseTagString(tagsText)
    }

#if os(iOS)
    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Title", text: $title)
                        .focused($isTitleFocused)
                        .onSubmit(createTask)
                    Picker("Status", selection: $column) {
                        ForEach(KanbanColumn.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    Picker("Priority", selection: $priority) {
                        ForEach(TaskPriority.allCases) { option in
                            Label(option.title, systemImage: option.symbolName).tag(option)
                        }
                    }
                    Toggle("Due Date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Date", selection: $dueDate, displayedComponents: .date)
                    }
                    TextField("Tags (comma or space separated)", text: $tagsText)
                }
                Section("Notes (Markdown)") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                        .accessibilityLabel("Markdown notes")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add Task", action: createTask)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { isTitleFocused = true }
        }
    }
#else
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(project.accentColor)
                        .frame(width: 9, height: 9)
                    Text("New Task in \(project.name)")
                        .font(.system(size: 14, weight: .semibold))
                }
                Spacer()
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

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Title
                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("TITLE")
                        TextField("What needs to get done?", text: $title)
                            .textFieldStyle(.plain)
                            .font(.system(size: 15, weight: .semibold))
                            .focused($isTitleFocused)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(fieldBackground)
                            .onSubmit {
                                createTask()
                            }
                    }

                    // Column & Priority row
                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            fieldLabel("COLUMN")
                            HStack(spacing: 4) {
                                ForEach(KanbanColumn.allCases) { col in
                                    Button {
                                        column = col
                                    } label: {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(col.tintColor)
                                                .frame(width: 6, height: 6)
                                            Text(col.title)
                                                .font(.system(size: 11.5, weight: column == col ? .semibold : .medium))
                                                .lineLimit(1)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5.5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(column == col ? col.tintColor.opacity(0.16) : Theme.controlBackground)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(column == col ? col.tintColor.opacity(0.45) : Theme.hairlineBorder, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Spacer(minLength: 0)
                    }

                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            fieldLabel("PRIORITY")
                            HStack(spacing: 4) {
                                ForEach(TaskPriority.allCases) { level in
                                    Button {
                                        priority = level
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: level.symbolName)
                                                .font(.system(size: 9.5, weight: .bold))
                                            Text(level.title)
                                                .font(.system(size: 11.5, weight: priority == level ? .semibold : .medium))
                                        }
                                        .foregroundStyle(priority == level ? level.tintColor : .secondary)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5.5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(priority == level ? level.tintColor.opacity(0.15) : Theme.controlBackground)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(priority == level ? level.tintColor.opacity(0.45) : Theme.hairlineBorder, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 6) {
                            fieldLabel("DUE DATE")
                            HStack(spacing: 8) {
                                Toggle("", isOn: $hasDueDate)
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                    .controlSize(.small)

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
                            .frame(height: 28)
                        }
                    }

                    // Tags
                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("TAGS (COMMA OR SPACE SEPARATED)")
                        TextField("e.g. design, frontend, urgent", text: $tagsText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(fieldBackground)

                        if !parsedTags.isEmpty {
                            HStack(spacing: 5) {
                                ForEach(parsedTags, id: \.self) { tag in
                                    TagChipView(tag: tag)
                                }
                            }
                            .padding(.top, 2)
                        }
                    }

                    // Markdown Notes
                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("NOTES (MARKDOWN)")
                        TextEditor(text: $notes)
                            .font(.system(size: 12.5))
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(minHeight: 96)
                            .background(fieldBackground)
                    }
                }
                .padding(20)
            }

            Divider().opacity(0.5)

            // Footer
            HStack {
                Text("Press Return in title to save quickly")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button("Add Task") {
                    createTask()
                }
                .buttonStyle(PillButtonStyle(prominent: true, tint: project.accentColor))
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 520, height: 500)
        .onAppear {
            isTitleFocused = true
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.secondary)
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Theme.controlBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
            )
    }
#endif

    private func createTask() {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        withAnimation(Theme.springAnimation) {
            let task = BoardService.createTask(
                in: project,
                title: cleaned,
                notes: notes,
                column: column,
                priority: priority,
                tags: parsedTags,
                dueDate: hasDueDate ? dueDate : nil,
                context: modelContext
            )
            try? modelContext.save()
            appState.selectedTaskID = task.id
        }
        appState.showToast("Added to \(column.title)")
        dismiss()
    }
}
