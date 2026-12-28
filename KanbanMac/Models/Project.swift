import Foundation
import SwiftData
import SwiftUI

@Model
public final class Project {
    public var id: UUID
    public var name: String
    public var colorHex: String
    public var iconName: String
    public var sortOrder: Int
    public var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TaskItem.project)
    public var tasks: [TaskItem]

    public init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = ProjectPalette.defaultHex,
        iconName: String = "rectangle.3.group",
        sortOrder: Int = 0,
        createdAt: Date = Date(),
        tasks: [TaskItem] = []
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.iconName = iconName
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.tasks = tasks
    }

    public var keyPrefix: String {
        let words = name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        if words.count >= 2 {
            let initials = words.prefix(3).compactMap { $0.first.map(String.init) }.joined()
            return initials.uppercased()
        }
        let cleaned = (words.first ?? "TSK").prefix(3)
        return String(cleaned).uppercased()
    }

    public var accentColor: Color {
        Color(hex: colorHex)
    }

    public var activeTasks: [TaskItem] {
        tasks.filter { !$0.isArchived }
    }

    public var archivedTasks: [TaskItem] {
        tasks
            .filter { $0.isArchived }
            .sorted { ($0.completedAt ?? $0.updatedAt) > ($1.completedAt ?? $1.updatedAt) }
    }

    public var activeTaskCount: Int {
        tasks.reduce(0) { $0 + ($1.isArchived ? 0 : 1) }
    }

    public var doneTaskCount: Int {
        tasks.reduce(0) { $0 + (!$1.isArchived && $1.column == .done ? 1 : 0) }
    }

    public var openTaskCount: Int {
        tasks.reduce(0) { $0 + (!$1.isArchived && $1.column != .done ? 1 : 0) }
    }
}

public enum ProjectPalette {
    public static let defaultHex = "#525866"

    public static let colors: [(name: String, hex: String)] = [
        ("Graphite", "#525866"),
        ("Silver", "#7B818C"),
        ("Space Grey", "#3F434A"),
        ("Titanium", "#88837A"),
        ("Steel", "#566C85"),
        ("Slate", "#537075"),
        ("Sage", "#587565"),
        ("Bronze", "#856E59"),
    ]

    public static let icons: [String] = [
        "rectangle.3.group",
        "globe",
        "sparkles",
        "terminal",
        "hammer",
        "bolt",
        "book.closed",
        "leaf",
        "cpu",
        "paintbrush",
        "rocket",
        "tray.full",
    ]
}
