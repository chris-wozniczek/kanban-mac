import SwiftUI

struct FilterBarView: View {
    @Environment(AppState.self) private var appState
    let project: Project

    @FocusState private var isSearchFocused: Bool

    private var availableTags: [String] {
        BoardService.allTags(in: project)
    }

#if os(iOS)
    var body: some View {
        @Bindable var state = appState

        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search tasks", text: $state.filter.searchText)
                .focused($isSearchFocused)
                .submitLabel(.search)
                .onSubmit { isSearchFocused = false }

            if !appState.filter.searchText.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") {
                    appState.filter.searchText = ""
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
            }

            Menu {
                Picker("Priority", selection: $state.filter.priority) {
                    Text("All Priorities").tag(nil as TaskPriority?)
                    ForEach(TaskPriority.allCases.reversed()) { priority in
                        Label(priority.title, systemImage: priority.symbolName).tag(priority as TaskPriority?)
                    }
                }
                if !availableTags.isEmpty {
                    Picker("Tag", selection: $state.filter.tag) {
                        Text("All Tags").tag(nil as String?)
                        ForEach(availableTags, id: \.self) { tag in
                            Text("#\(tag)").tag(tag as String?)
                        }
                    }
                }
                if appState.filter.isActive {
                    Button("Clear Filters", systemImage: "xmark.circle") {
                        appState.filter.clear()
                    }
                }
            } label: {
                Label("Filters", systemImage: "line.3.horizontal.decrease.circle")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(appState.filter.priority != nil || appState.filter.tag != nil ? Color.accentColor : .secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .padding(.leading, 12)
        .background(Theme.controlBackground, in: RoundedRectangle(cornerRadius: 10))
    }
#else
    var body: some View {
        @Bindable var state = appState

        HStack(spacing: 10) {
            // Search box
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)

                TextField("Search tasks, notes, or tags…", text: $state.filter.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .focused($isSearchFocused)

                if !appState.filter.searchText.isEmpty {
                    Button {
                        appState.filter.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("⌘F")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: 300)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Theme.controlBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isSearchFocused ? Color.accentColor.opacity(0.75) : Theme.hairlineBorder,
                        lineWidth: isSearchFocused ? 1.5 : 1
                    )
            )

            // Priority segmented pills
            HStack(spacing: 2) {
                priorityChip(label: "All", priority: nil)
                ForEach(TaskPriority.allCases.reversed()) { priority in
                    priorityChip(label: priority.title, priority: priority)
                }
            }
            .padding(2.5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Theme.controlBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
            )

            // Tag filter menu
            if !availableTags.isEmpty {
                Menu {
                    Button {
                        appState.filter.tag = nil
                    } label: {
                        HStack {
                            Text("All Tags")
                            if appState.filter.tag == nil {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    Divider()
                    ForEach(availableTags, id: \.self) { tag in
                        Button {
                            appState.filter.tag = tag
                        } label: {
                            HStack {
                                Text("#\(tag)")
                                if appState.filter.tag == tag {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "tag")
                            .font(.system(size: 11, weight: .medium))
                        Text(appState.filter.tag.map { "#\($0)" } ?? "Tag")
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(appState.filter.tag != nil ? Color.accentColor : Color.primary)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(appState.filter.tag != nil ? Color.accentColor.opacity(0.12) : Theme.controlBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(
                            appState.filter.tag != nil ? Color.accentColor.opacity(0.35) : Theme.hairlineBorder,
                            lineWidth: 1
                        )
                )
            }

            if appState.filter.isActive {
                Button {
                    withAnimation(Theme.snappyAnimation) {
                        appState.filter.clear()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("Clear")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }

            Spacer()
        }
        .onChange(of: appState.searchFocusTrigger) { _, _ in
            isSearchFocused = true
        }
    }

    private func priorityChip(label: String, priority: TaskPriority?) -> some View {
        let isSelected = appState.filter.priority == priority
        return Button {
            withAnimation(Theme.snappyAnimation) {
                appState.filter.priority = priority
            }
        } label: {
            HStack(spacing: 4) {
                if let priority {
                    Circle()
                        .fill(priority.tintColor)
                        .frame(width: 6, height: 6)
                }
                Text(label)
                    .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
            }
            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isSelected ? Color.primary.opacity(0.10) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
    }
#endif
}
