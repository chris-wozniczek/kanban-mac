import Foundation
import SwiftData

public enum DueDateStatus: Equatable, Sendable {
    case none
    case overdue
    case today
    case upcoming
}

@Model
public final class TaskItem {
    public var id: UUID
    public var title: String
    public var notes: String
    public var columnRaw: String
    public var priorityRaw: Int
    public var tags: [String]
    public var dueDate: Date?
    public var issueNumber: Int
    public var sortOrder: Int
    public var isArchived: Bool
    public var createdAt: Date
    public var updatedAt: Date
    public var completedAt: Date?

    public var project: Project?

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        column: KanbanColumn = .backlog,
        priority: TaskPriority = .medium,
        tags: [String] = [],
        dueDate: Date? = nil,
        issueNumber: Int = 1,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        completedAt: Date? = nil,
        project: Project? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.columnRaw = column.rawValue
        self.priorityRaw = priority.rawValue
        self.tags = tags
        self.dueDate = dueDate
        self.issueNumber = issueNumber
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.completedAt = completedAt ?? (column == .done ? createdAt : nil)
        self.project = project
    }

    public var column: KanbanColumn {
        get { KanbanColumn(rawValue: columnRaw) ?? .backlog }
        set { columnRaw = newValue.rawValue }
    }

    public var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    public var issueKey: String {
        let prefix = project?.keyPrefix ?? "TSK"
        return "\(prefix)-\(max(1, issueNumber))"
    }

    public func dueDateStatus(referenceDate: Date = Date(), calendar: Calendar = .current) -> DueDateStatus {
        guard let dueDate else { return .none }
        if column == .done { return .upcoming }
        let startOfToday = calendar.startOfDay(for: referenceDate)
        let startOfDue = calendar.startOfDay(for: dueDate)
        if startOfDue < startOfToday {
            return .overdue
        } else if startOfDue == startOfToday {
            return .today
        } else {
            return .upcoming
        }
    }
}
