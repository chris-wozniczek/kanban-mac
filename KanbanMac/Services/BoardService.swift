import Foundation
import SwiftData

public struct TaskFilter: Equatable, Sendable {
    public var searchText: String
    public var priority: TaskPriority?
    public var tag: String?

    public init(searchText: String = "", priority: TaskPriority? = nil, tag: String? = nil) {
        self.searchText = searchText
        self.priority = priority
        self.tag = tag
    }

    public var isActive: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || priority != nil
            || tag != nil
    }

    public mutating func clear() {
        searchText = ""
        priority = nil
        tag = nil
    }
}

public enum BoardService {
    public static func normalizeTags(_ rawTags: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for tag in rawTags {
            let cleaned = tag
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "#", with: "")
                .lowercased()
            guard !cleaned.isEmpty, !seen.contains(cleaned) else { continue }
            seen.insert(cleaned)
            result.append(cleaned)
        }
        return result
    }

    public static func parseTagString(_ input: String) -> [String] {
        let parts = input.split(whereSeparator: { $0 == "," || $0 == " " || $0 == ";" }).map(String.init)
        return normalizeTags(parts)
    }

    public static func orderedTasks(in project: Project, column: KanbanColumn) -> [TaskItem] {
        project.tasks
            .filter { !$0.isArchived && $0.column == column }
            .sorted { lhs, rhs in
                if lhs.sortOrder != rhs.sortOrder {
                    return lhs.sortOrder < rhs.sortOrder
                }
                return lhs.createdAt < rhs.createdAt
            }
    }

    public static func filteredTasks(
        in project: Project,
        column: KanbanColumn,
        filter: TaskFilter
    ) -> [TaskItem] {
        let query = filter.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return orderedTasks(in: project, column: column).filter { task in
            if let filterPriority = filter.priority, task.priority != filterPriority {
                return false
            }
            if let filterTag = filter.tag, !task.tags.contains(where: { $0.caseInsensitiveCompare(filterTag) == .orderedSame }) {
                return false
            }
            if !query.isEmpty {
                let matchesTitle = task.title.lowercased().contains(query)
                let matchesNotes = task.notes.lowercased().contains(query)
                let keyLower = task.issueKey.lowercased()
                let isFullIssueKeyQuery = query.range(of: #"^[a-z]+-\d+$"#, options: .regularExpression) != nil
                let matchesKey = isFullIssueKeyQuery ? (keyLower == query) : keyLower.contains(query)
                let matchesTag = task.tags.contains { $0.lowercased().contains(query) }
                if !(matchesTitle || matchesNotes || matchesKey || matchesTag) {
                    return false
                }
            }
            return true
        }
    }

    public static func allTags(in project: Project) -> [String] {
        var tags = Set<String>()
        for task in project.tasks where !task.isArchived {
            for tag in task.tags {
                tags.insert(tag)
            }
        }
        return tags.sorted()
    }

    @discardableResult
    public static func createTask(
        in project: Project,
        title: String,
        notes: String = "",
        column: KanbanColumn = .backlog,
        priority: TaskPriority = .medium,
        tags: [String] = [],
        dueDate: Date? = nil,
        context: ModelContext
    ) -> TaskItem {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let existing = orderedTasks(in: project, column: column)
        let nextOrder = (existing.last?.sortOrder ?? -1) + 1
        let nextIssueNumber = (project.tasks.map(\.issueNumber).max() ?? 0) + 1
        let now = Date()
        let item = TaskItem(
            title: trimmedTitle.isEmpty ? "Untitled Task" : trimmedTitle,
            notes: notes,
            column: column,
            priority: priority,
            tags: normalizeTags(tags),
            dueDate: dueDate,
            issueNumber: nextIssueNumber,
            sortOrder: nextOrder,
            createdAt: now,
            updatedAt: now,
            completedAt: column == .done ? now : nil,
            project: project
        )
        project.tasks.append(item)
        context.insert(item)
        return item
    }

    public static func moveTask(
        _ task: TaskItem,
        to destinationColumn: KanbanColumn,
        before targetTaskID: UUID? = nil,
        in project: Project
    ) {
        let sourceColumn = task.column
        var destinationList = orderedTasks(in: project, column: destinationColumn)
            .filter { $0.id != task.id }

        if let targetID = targetTaskID,
           let insertionIndex = destinationList.firstIndex(where: { $0.id == targetID }) {
            destinationList.insert(task, at: insertionIndex)
        } else {
            destinationList.append(task)
        }

        let now = Date()
        task.column = destinationColumn
        task.updatedAt = now
        if destinationColumn == .done {
            if task.completedAt == nil {
                task.completedAt = now
            }
        } else {
            task.completedAt = nil
        }

        for (index, item) in destinationList.enumerated() {
            item.sortOrder = index
        }

        if sourceColumn != destinationColumn {
            let sourceList = orderedTasks(in: project, column: sourceColumn)
            for (index, item) in sourceList.enumerated() {
                item.sortOrder = index
            }
        }
    }

    @discardableResult
    public static func archiveDoneTasks(in project: Project) -> Int {
        let doneTasks = orderedTasks(in: project, column: .done)
        let now = Date()
        for task in doneTasks {
            task.isArchived = true
            task.updatedAt = now
            if task.completedAt == nil {
                task.completedAt = now
            }
        }
        return doneTasks.count
    }

    public static func restoreTask(_ task: TaskItem, to column: KanbanColumn = .done, in project: Project) {
        let existing = orderedTasks(in: project, column: column)
        task.isArchived = false
        task.column = column
        task.sortOrder = (existing.last?.sortOrder ?? -1) + 1
        task.updatedAt = Date()
        if column != .done {
            task.completedAt = nil
        }
    }

    public static func deleteTask(_ task: TaskItem, context: ModelContext) {
        if let project = task.project {
            let column = task.column
            project.tasks.removeAll { $0.id == task.id }
            context.delete(task)
            let remaining = orderedTasks(in: project, column: column)
            for (index, item) in remaining.enumerated() {
                item.sortOrder = index
            }
        } else {
            context.delete(task)
        }
    }

    @discardableResult
    public static func createProject(
        name: String,
        colorHex: String = ProjectPalette.defaultHex,
        iconName: String = "rectangle.3.group",
        existingProjects: [Project],
        context: ModelContext
    ) -> Project {
        let nextOrder = (existingProjects.map(\.sortOrder).max() ?? -1) + 1
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let project = Project(
            name: trimmed.isEmpty ? "Untitled Project" : trimmed,
            colorHex: colorHex,
            iconName: iconName,
            sortOrder: nextOrder
        )
        context.insert(project)
        return project
    }
}
