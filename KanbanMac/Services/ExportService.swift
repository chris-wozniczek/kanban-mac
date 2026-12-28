import Foundation

public struct ExportPayload: Codable, Sendable {
    public let exportedAt: Date
    public let appVersion: String
    public let projects: [ExportProject]
}

public struct ExportProject: Codable, Sendable {
    public let id: UUID
    public let name: String
    public let colorHex: String
    public let iconName: String
    public let createdAt: Date
    public let tasks: [ExportTask]
}

public struct ExportTask: Codable, Sendable {
    public let id: UUID
    public let title: String
    public let notes: String
    public let column: String
    public let priority: String
    public let tags: [String]
    public let dueDate: Date?
    public let sortOrder: Int
    public let isArchived: Bool
    public let createdAt: Date
    public let updatedAt: Date
    public let completedAt: Date?
}

public enum ExportService {
    public static func exportJSON(projects: [Project], exportedAt: Date = Date()) throws -> Data {
        let payload = ExportPayload(
            exportedAt: exportedAt,
            appVersion: "1.0.0",
            projects: projects.sorted { $0.sortOrder < $1.sortOrder }.map { project in
                let sortedTasks = project.tasks.sorted { lhs, rhs in
                    if lhs.isArchived != rhs.isArchived {
                        return !lhs.isArchived
                    }
                    if lhs.column.sortIndex != rhs.column.sortIndex {
                        return lhs.column.sortIndex < rhs.column.sortIndex
                    }
                    return lhs.sortOrder < rhs.sortOrder
                }
                return ExportProject(
                    id: project.id,
                    name: project.name,
                    colorHex: project.colorHex,
                    iconName: project.iconName,
                    createdAt: project.createdAt,
                    tasks: sortedTasks.map { task in
                        ExportTask(
                            id: task.id,
                            title: task.title,
                            notes: task.notes,
                            column: task.column.rawValue,
                            priority: task.priority.exportLabel,
                            tags: task.tags,
                            dueDate: task.dueDate,
                            sortOrder: task.sortOrder,
                            isArchived: task.isArchived,
                            createdAt: task.createdAt,
                            updatedAt: task.updatedAt,
                            completedAt: task.completedAt
                        )
                    }
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    public static func exportMarkdown(project: Project, includeArchived: Bool = false) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.calendar = Calendar(identifier: .gregorian)
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd"

        var lines: [String] = []
        lines.append("# \(project.name)")
        lines.append("")

        for column in KanbanColumn.allCases {
            let tasks = BoardService.orderedTasks(in: project, column: column)
            lines.append("## \(column.title) (\(tasks.count))")
            lines.append("")
            if tasks.isEmpty {
                lines.append("_No tasks_")
                lines.append("")
                continue
            }
            for task in tasks {
                lines.append(formatMarkdownTask(task, checked: column == .done, formatter: dateFormatter))
                if !task.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    for noteLine in task.notes.components(separatedBy: .newlines) {
                        lines.append("  \(noteLine)")
                    }
                }
            }
            lines.append("")
        }

        if includeArchived {
            let archived = project.archivedTasks
            if !archived.isEmpty {
                lines.append("## Archived (\(archived.count))")
                lines.append("")
                for task in archived {
                    lines.append(formatMarkdownTask(task, checked: true, formatter: dateFormatter))
                }
                lines.append("")
            }
        }

        return lines.joined(separator: "\n")
    }

    public static func exportMarkdown(projects: [Project], includeArchived: Bool = false) -> String {
        projects
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { exportMarkdown(project: $0, includeArchived: includeArchived) }
            .joined(separator: "\n---\n\n")
    }

    private static func formatMarkdownTask(_ task: TaskItem, checked: Bool, formatter: DateFormatter) -> String {
        let box = checked ? "[x]" : "[ ]"
        var parts: [String] = ["- \(box) **\(task.title)**", "[\(task.priority.title)]"]
        if !task.tags.isEmpty {
            parts.append(task.tags.map { "#\($0)" }.joined(separator: " "))
        }
        if let dueDate = task.dueDate {
            parts.append("(Due: \(formatter.string(from: dueDate)))")
        }
        return parts.joined(separator: " ")
    }
}
