import SwiftData
import SwiftUI

struct ProjectEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    let existingProjects: [Project]
    let projectToEdit: Project?

    @State private var name: String
    @State private var colorHex: String
    @State private var iconName: String
    @FocusState private var isNameFocused: Bool

    init(existingProjects: [Project], projectToEdit: Project?) {
        self.existingProjects = existingProjects
        self.projectToEdit = projectToEdit
        self._name = State(initialValue: projectToEdit?.name ?? "")
        self._colorHex = State(initialValue: projectToEdit?.colorHex ?? ProjectPalette.defaultHex)
        self._iconName = State(initialValue: projectToEdit?.iconName ?? "rectangle.3.group")
    }

#if os(iOS)
    var body: some View {
        NavigationStack {
            Form {
                Section("Project") {
                    TextField("Project name", text: $name)
                        .focused($isNameFocused)
                        .onSubmit(save)
                    Picker("Color", selection: $colorHex) {
                        ForEach(ProjectPalette.colors, id: \.hex) { entry in
                            Label(entry.name, systemImage: "circle.fill")
                                .foregroundStyle(Color(hex: entry.hex))
                                .tag(entry.hex)
                        }
                    }
                }
                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 8) {
                        ForEach(ProjectPalette.icons, id: \.self) { symbol in
                            Button {
                                iconName = symbol
                            } label: {
                                Image(systemName: symbol)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(
                                        iconName == symbol ? Color(hex: colorHex).opacity(0.20) : Theme.controlBackground,
                                        in: RoundedRectangle(cornerRadius: 8)
                                    )
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(symbol.replacingOccurrences(of: ".", with: " "))
                            .accessibilityAddTraits(iconName == symbol ? .isSelected : [])
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(projectToEdit == nil ? "New Project" : "Edit Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
#else
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(projectToEdit == nil ? "New Project" : "Edit Project")
                    .font(.system(size: 14, weight: .semibold))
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

            VStack(alignment: .leading, spacing: 18) {
                // Live preview header
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(hex: colorHex).opacity(0.18))
                            .frame(width: 40, height: 40)
                        Image(systemName: iconName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color(hex: colorHex))
                    }

                    TextField("Project name", text: $name)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .semibold))
                        .focused($isNameFocused)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Theme.controlBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                        )
                        .onSubmit {
                            save()
                        }
                }

                // Accent color picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("COLOR")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 10) {
                        ForEach(ProjectPalette.colors, id: \.hex) { entry in
                            Button {
                                colorHex = entry.hex
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: entry.hex))
                                        .frame(width: 24, height: 24)
                                    if colorHex == entry.hex {
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: 2)
                                            .frame(width: 18, height: 18)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .help(entry.name)
                        }
                    }
                }

                // Icon grid
                VStack(alignment: .leading, spacing: 8) {
                    Text("ICON")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(ProjectPalette.icons, id: \.self) { symbol in
                            let selected = iconName == symbol
                            Button {
                                iconName = symbol
                            } label: {
                                Image(systemName: symbol)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(selected ? Color(hex: colorHex) : .secondary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selected ? Color(hex: colorHex).opacity(0.15) : Theme.controlBackground)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(selected ? Color(hex: colorHex).opacity(0.55) : Theme.hairlineBorder, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)

            Divider().opacity(0.5)

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.cancelAction)

                Button(projectToEdit == nil ? "Create Project" : "Save") {
                    save()
                }
                .buttonStyle(PillButtonStyle(prominent: true, tint: Color(hex: colorHex)))
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 400)
        .onAppear {
            isNameFocused = true
        }
    }
#endif

    private func save() {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if let project = projectToEdit {
            project.name = cleaned
            project.colorHex = colorHex
            project.iconName = iconName
            try? modelContext.save()
            appState.showToast("Updated project")
        } else {
            let created = BoardService.createProject(
                name: cleaned,
                colorHex: colorHex,
                iconName: iconName,
                existingProjects: existingProjects,
                context: modelContext
            )
            try? modelContext.save()
            appState.selectedProjectID = created.id
            appState.selectedTaskID = nil
            appState.showToast("Created \"\(created.name)\"")
        }
        dismiss()
    }
}
