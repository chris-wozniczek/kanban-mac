import SwiftUI

public enum KanbanColumn: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case backlog
    case inProgress
    case blocked
    case done

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .backlog: return "Backlog"
        case .inProgress: return "In Progress"
        case .blocked: return "Blocked"
        case .done: return "Done"
        }
    }

    public var systemImage: String {
        switch self {
        case .backlog: return "tray"
        case .inProgress: return "circle.lefthalf.filled"
        case .blocked: return "exclamationmark.octagon"
        case .done: return "checkmark.circle.fill"
        }
    }

    public var tintColor: Color {
        switch self {
        case .backlog: return Color(red: 0.56, green: 0.58, blue: 0.62)
        case .inProgress: return Color(red: 0.40, green: 0.52, blue: 0.68)
        case .blocked: return Color(red: 0.76, green: 0.38, blue: 0.38)
        case .done: return Color(red: 0.36, green: 0.60, blue: 0.48)
        }
    }

    public var sortIndex: Int {
        switch self {
        case .backlog: return 0
        case .inProgress: return 1
        case .blocked: return 2
        case .done: return 3
        }
    }

    public var shortcutDigit: String {
        "\(sortIndex + 1)"
    }

    public var previous: KanbanColumn? {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self), idx > 0 else { return nil }
        return all[idx - 1]
    }

    public var next: KanbanColumn? {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self), idx + 1 < all.count else { return nil }
        return all[idx + 1]
    }
}
