import SwiftData
import SwiftUI

struct BoardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    let project: Project
    let allProjects: [Project]

#if os(iOS)
    @State private var selectedColumn: KanbanColumn = .backlog

    var body: some View {
        VStack(spacing: 8) {
            FilterBarView(project: project)
                .padding(.horizontal, 12)

            HStack(spacing: 4) {
                ForEach(KanbanColumn.allCases) { column in
                    columnTab(column)
                }
            }
            .padding(4)
            .background(Theme.columnBackground, in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 12)

            TabView(selection: $selectedColumn) {
                ForEach(KanbanColumn.allCases) { column in
                    KanbanColumnView(project: project, column: column)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 8)
                        .tag(column)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    appState.openQuickAdd(column: selectedColumn)
                } label: {
                    Label("New Task", systemImage: "plus")
                }

                Menu {
                    Button {
                        appState.isArchivePresented = true
                    } label: {
                        Label("Archive", systemImage: "archivebox")
                    }
                    Button {
                        appState.exportProjectAsJSON(project)
                    } label: {
                        Label("Export Board as JSON…", systemImage: "curlybraces")
                    }
                    Button {
                        appState.exportProjectAsMarkdown(project)
                    } label: {
                        Label("Export Board as Markdown…", systemImage: "doc.text")
                    }
                    Button {
                        appState.exportAllAsJSON(allProjects)
                    } label: {
                        Label("Export All Projects (JSON)…", systemImage: "square.and.arrow.up.on.square")
                    }
                    Button {
                        appState.editingProject = project
                    } label: {
                        Label("Edit Project", systemImage: "pencil")
                    }
                } label: {
                    Label("Board Actions", systemImage: "ellipsis")
                }
            }
        }
    }

    private func columnTab(_ column: KanbanColumn) -> some View {
        let filteredCount = BoardService.filteredTasks(in: project, column: column, filter: appState.filter).count
        let totalCount = BoardService.orderedTasks(in: project, column: column).count
        let count = filteredCount == totalCount ? "\(totalCount)" : "\(filteredCount)/\(totalCount)"

        return Button {
            withAnimation(Theme.snappyAnimation) {
                selectedColumn = column
            }
        } label: {
            VStack(spacing: 2) {
                Text(column.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(count)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                selectedColumn == column ? Theme.controlBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: 9)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(column.title)
        .accessibilityValue(count)
        .accessibilityAddTraits(selectedColumn == column ? .isSelected : [])
    }
#else
    var body: some View {
        VStack(spacing: 0) {
            headerBar
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 10)

            FilterBarView(project: project)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            Divider()
                .opacity(0.45)

            GeometryReader { proxy in
                let horizontalPadding: CGFloat = 20
                let spacing: CGFloat = 14
                let available = proxy.size.width - horizontalPadding * 2 - spacing * 3
                let columnWidth = max(230, available / 4)

                ScrollView(.horizontal, showsIndicators: available / 4 < 230) {
                    HStack(alignment: .top, spacing: spacing) {
                        ForEach(KanbanColumn.allCases) { column in
                            KanbanColumnView(
                                project: project,
                                column: column
                            )
                            .frame(width: columnWidth)
                            .frame(maxHeight: .infinity)
                        }
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, 16)
                    .frame(minHeight: proxy.size.height)
                }
            }
        }
        .onKeyPress(.return) {
            if let task = appState.selectedTask(in: project) {
                appState.editingTask = task
                return .handled
            }
            return .ignored
        }
        .onKeyPress(.escape) {
            if appState.selectedTaskID != nil {
                appState.selectedTaskID = nil
                return .handled
            }
            return .ignored
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(project.accentColor.opacity(0.16))
                    .frame(width: 34, height: 34)
                Image(systemName: project.iconName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(project.accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(project.name)
                        .font(.system(size: 18, weight: .bold))
                        .lineLimit(1)

                    Button {
                        appState.editingProject = project
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .help("Edit Project")
                }

                HStack(spacing: 10) {
                    Text("\(project.openTaskCount) active")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Text("·")
                        .foregroundStyle(.quaternary)
                    Text("\(project.doneTaskCount) done")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    appState.isArchivePresented = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "archivebox")
                            .font(.system(size: 11.5, weight: .medium))
                        Text("Archive")
                        if !project.archivedTasks.isEmpty {
                            Text("\(project.archivedTasks.count)")
                                .font(.system(size: 10.5, weight: .semibold))
                                .monospacedDigit()
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.primary.opacity(0.08)))
                        }
                    }
                }
                .buttonStyle(PillButtonStyle())
                .help("View archived tasks")

                Menu {
                    Button {
                        appState.exportProjectAsJSON(project)
                    } label: {
                        Label("Export Board as JSON…", systemImage: "curlybraces")
                    }
                    Button {
                        appState.exportProjectAsMarkdown(project)
                    } label: {
                        Label("Export Board as Markdown…", systemImage: "doc.text")
                    }
                    Divider()
                    Button {
                        appState.exportAllAsJSON(allProjects)
                    } label: {
                        Label("Export All Projects (JSON)…", systemImage: "square.and.arrow.up.on.square")
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 11.5, weight: .medium))
                        Text("Export")
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Theme.controlBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Theme.hairlineBorder, lineWidth: 1)
                )
                .help("Export tasks as JSON or Markdown")

                Button {
                    appState.openQuickAdd(column: .backlog)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 11.5, weight: .bold))
                        Text("New Task")
                    }
                }
                .buttonStyle(PillButtonStyle(prominent: true, tint: project.accentColor))
                .help("Quick Add Task (⌘N)")
            }
        }
    }
#endif
}
