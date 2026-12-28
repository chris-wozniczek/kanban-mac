import SwiftUI

public enum TaskPriority: Int, Codable, CaseIterable, Identifiable, Comparable, Hashable, Sendable {
    case low = 0
    case medium = 1
    case high = 2

    public var id: Int { rawValue }

    public static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var title: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }

    public var exportLabel: String {
        switch self {
        case .low: return "low"
        case .medium: return "medium"
        case .high: return "high"
        }
    }

    public var symbolName: String {
        switch self {
        case .low: return "arrow.down"
        case .medium: return "minus"
        case .high: return "arrow.up"
        }
    }

    public var tintColor: Color {
        switch self {
        case .low: return Color(red: 0.54, green: 0.56, blue: 0.60)
        case .medium: return Color(red: 0.66, green: 0.56, blue: 0.36)
        case .high: return Color(red: 0.78, green: 0.36, blue: 0.36)
        }
    }
}
